import Foundation

@MainActor
final class MemoryAllocationStore: ObservableObject {
    @Published private(set) var snapshot: MemorySnapshot?
    @Published var selectedLimitGB: Double = 1
    @Published private(set) var isRefreshing = false
    @Published private(set) var isApplying = false
    @Published private(set) var isInstallingHelper = false
    @Published private(set) var helperStatus: PrivilegedHelperStatus = .notRegistered
    @Published private(set) var notice: OperationNotice?

    private let service: MemoryLimitServicing
    private let policy: MemorySafetyPolicy
    private var hasLoaded = false

    init(
        service: MemoryLimitServicing = SystemMemoryLimitService(),
        policy: MemorySafetyPolicy = MemorySafetyPolicy()
    ) {
        self.service = service
        self.policy = policy
    }

    var isBusy: Bool {
        isRefreshing || isApplying || isInstallingHelper
    }

    var menuBarSystemImage: String {
        if helperStatus.isEnabled {
            return "memorychip"
        }
        return "memorychip.fill"
    }

    var selectedLimitMB: Int {
        Int(selectedLimitGB.rounded()) * 1_024
    }

    var maximumSelectableGB: Int {
        guard let snapshot else {
            return 0
        }
        return policy.maximumLimitMB(totalMemoryMB: snapshot.totalMemoryMB) / 1_024
    }

    var reservedSystemMemoryMB: Int {
        guard let snapshot else {
            return 0
        }
        return max(0, snapshot.totalMemoryMB - selectedLimitMB)
    }

    var canApply: Bool {
        snapshot?.isSupported == true
            && helperStatus.isEnabled
            && maximumSelectableGB >= 1
            && !isBusy
    }

    var canRestoreDefault: Bool {
        snapshot?.isSupported == true
            && helperStatus.isEnabled
            && snapshot?.usesSystemDefault == false
            && !isBusy
    }

    var presetsGB: [Int] {
        policy.presetsGB(maximumGB: maximumSelectableGB)
    }

    func loadIfNeeded() async {
        guard !hasLoaded else {
            return
        }
        hasLoaded = true
        helperStatus = service.prepareHelperIfNeeded()
        await refresh(showSuccess: false)
    }

    func refresh(showSuccess: Bool = true) async {
        guard !isBusy else {
            return
        }

        isRefreshing = true
        defer { isRefreshing = false }

        do {
            helperStatus = service.helperStatus()
            let newSnapshot = try service.readSnapshot()
            snapshot = newSnapshot
            synchronizeSelection(with: newSnapshot)
            if showSuccess {
                notice = OperationNotice(kind: .success, message: "Memory status refreshed.")
            }
        } catch {
            notice = OperationNotice(kind: .error, message: error.localizedDescription)
        }
    }

    func installHelper() {
        guard !isBusy else {
            return
        }

        isInstallingHelper = true
        helperStatus = service.requestHelperInstallation()
        isInstallingHelper = false

        switch helperStatus {
        case .enabled:
            notice = OperationNotice(
                kind: .success,
                message: "The privileged helper is ready."
            )
        case .requiresApproval:
            notice = OperationNotice(
                kind: .information,
                message: "Allow Silicon VRAM in Login Items & Extensions."
            )
        case .failed(let message):
            notice = OperationNotice(kind: .error, message: message)
        default:
            break
        }
    }

    func openHelperSettings() {
        service.openHelperSettings()
    }

    func selectPreset(_ valueGB: Int) {
        selectedLimitGB = Double(min(max(1, valueGB), maximumSelectableGB))
    }

    func applySelectedLimit() async {
        guard let snapshot, let key = snapshot.sysctlKey else {
            notice = OperationNotice(
                kind: .error,
                message: "This Mac does not expose a supported VRAM control."
            )
            return
        }

        do {
            try policy.validate(
                limitMB: selectedLimitMB,
                totalMemoryMB: snapshot.totalMemoryMB
            )
        } catch {
            notice = OperationNotice(kind: .error, message: error.localizedDescription)
            return
        }

        if snapshot.configuredLimitMB == selectedLimitMB {
            notice = OperationNotice(
                kind: .information,
                message: "The selected VRAM limit is already active."
            )
            return
        }

        await performWrite(
            limitMB: selectedLimitMB,
            key: key,
            successMessage: "VRAM limit changed to \(MemoryFormatting.gibibytes(fromMB: selectedLimitMB))."
        )
    }

    func restoreSystemDefault() async {
        guard let snapshot, let key = snapshot.sysctlKey else {
            return
        }

        await performWrite(
            limitMB: 0,
            key: key,
            successMessage: "macOS system-default GPU memory behavior was restored."
        )
    }

    private func performWrite(limitMB: Int, key: String, successMessage: String) async {
        guard !isBusy else {
            return
        }

        isApplying = true
        notice = OperationNotice(
            kind: .information,
            message: "Applying the new kernel limit..."
        )
        defer { isApplying = false }

        do {
            try await service.setLimitMB(limitMB, using: key)
            let updatedSnapshot = try service.readSnapshot()
            snapshot = updatedSnapshot
            helperStatus = service.helperStatus()
            synchronizeSelection(with: updatedSnapshot)
            notice = OperationNotice(kind: .success, message: successMessage)
        } catch {
            notice = OperationNotice(kind: .error, message: error.localizedDescription)
        }
    }

    private func synchronizeSelection(with snapshot: MemorySnapshot) {
        let maximumGB = policy.maximumLimitMB(totalMemoryMB: snapshot.totalMemoryMB) / 1_024
        guard maximumGB >= 1 else {
            selectedLimitGB = 1
            return
        }

        let suggestedMB: Int
        if let configuredLimitMB = snapshot.configuredLimitMB, configuredLimitMB > 0 {
            suggestedMB = configuredLimitMB
        } else if let recommendedWorkingSetMB = snapshot.recommendedWorkingSetMB {
            suggestedMB = recommendedWorkingSetMB
        } else {
            suggestedMB = snapshot.totalMemoryMB * 2 / 3
        }

        let suggestedGB = Int((Double(suggestedMB) / 1_024).rounded())
        selectedLimitGB = Double(min(max(1, suggestedGB), maximumGB))
    }
}

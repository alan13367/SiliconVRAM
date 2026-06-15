import Foundation
import ServiceManagement

final class PrivilegedHelperManager {
    private let service = SMAppService.daemon(
        plistName: PrivilegedHelperConstants.launchDaemonPlistName
    )

    func status() -> PrivilegedHelperStatus {
        switch service.status {
        case .enabled:
            return .enabled
        case .requiresApproval:
            return .requiresApproval
        case .notRegistered:
            return .notRegistered
        case .notFound:
            return .notFound
        @unknown default:
            return .failed("macOS returned an unknown helper status.")
        }
    }

    func prepareIfNeeded() -> PrivilegedHelperStatus {
        let currentStatus = status()
        guard currentStatus == .notRegistered else {
            return currentStatus
        }
        return register()
    }

    func register() -> PrivilegedHelperStatus {
        do {
            try service.register()
        } catch {
            let updatedStatus = status()
            if updatedStatus == .requiresApproval {
                return updatedStatus
            }
            return .failed(error.localizedDescription)
        }
        return status()
    }

    func openSystemSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }

    func setLimitMB(_ limitMB: Int, key: String) async throws {
        let connection = NSXPCConnection(
            machServiceName: PrivilegedHelperConstants.machServiceName,
            options: .privileged
        )
        connection.remoteObjectInterface = NSXPCInterface(
            with: PrivilegedHelperProtocol.self
        )
        guard let requirement = CodeSigningRequirement.forCurrentTeam(
            bundleIdentifier: PrivilegedHelperConstants.helperBundleIdentifier
        ) else {
            throw MemoryLimitServiceError.invalidCodeSignature
        }
        connection.setCodeSigningRequirement(requirement)
        connection.activate()

        try await withCheckedThrowingContinuation {
            (continuation: CheckedContinuation<Void, Error>) in
            let proxy = connection.remoteObjectProxyWithErrorHandler { error in
                connection.invalidate()
                continuation.resume(throwing: error)
            }

            guard let helper = proxy as? PrivilegedHelperProtocol else {
                connection.invalidate()
                continuation.resume(throwing: MemoryLimitServiceError.helperUnavailable)
                return
            }

            helper.setLimit(megabytes: limitMB, key: key) { success, message in
                connection.invalidate()
                if success {
                    continuation.resume(returning: ())
                } else {
                    continuation.resume(
                        throwing: MemoryLimitServiceError.commandFailed(
                            message ?? "The helper rejected the request."
                        )
                    )
                }
            }
        }
    }
}

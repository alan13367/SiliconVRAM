import Darwin
import Foundation
import Metal

protocol MemoryLimitServicing {
    func readSnapshot() throws -> MemorySnapshot
    func helperStatus() -> PrivilegedHelperStatus
    func prepareHelperIfNeeded() -> PrivilegedHelperStatus
    func requestHelperInstallation() -> PrivilegedHelperStatus
    func openHelperSettings()
    func setLimitMB(_ limitMB: Int, using key: String) async throws
}

enum MemoryLimitServiceError: LocalizedError {
    case invalidKey
    case invalidValue
    case commandFailed(String)
    case helperUnavailable
    case invalidCodeSignature

    var errorDescription: String? {
        switch self {
        case .invalidKey:
            return "The detected VRAM control key is not supported."
        case .invalidValue:
            return "The requested VRAM limit is invalid."
        case .commandFailed(let message):
            return message.isEmpty
                ? "macOS could not change the VRAM limit."
                : "macOS could not change the VRAM limit: \(message)"
        case .helperUnavailable:
            return "The privileged helper is not enabled."
        case .invalidCodeSignature:
            return "This build does not have a valid development-team signature."
        }
    }
}

final class SystemMemoryLimitService: MemoryLimitServicing {
    private let helperManager: PrivilegedHelperManager
    private let supportedKeys = [
        "iogpu.wired_limit_mb",
        "debug.iogpu.wired_limit"
    ]

    init(helperManager: PrivilegedHelperManager = PrivilegedHelperManager()) {
        self.helperManager = helperManager
    }

    func readSnapshot() throws -> MemorySnapshot {
        let totalMemoryMB = Int(ProcessInfo.processInfo.physicalMemory / 1_048_576)
        let key = supportedKeys.first { sysctlInteger(named: $0) != nil }
        let configuredLimitMB = key.flatMap(sysctlInteger(named:))
        let recommendedWorkingSetMB = MTLCreateSystemDefaultDevice().map {
            Int($0.recommendedMaxWorkingSetSize / 1_048_576)
        }
        let isAppleSilicon = sysctlInteger(named: "hw.optional.arm64") == 1

        return MemorySnapshot(
            totalMemoryMB: totalMemoryMB,
            configuredLimitMB: configuredLimitMB,
            recommendedWorkingSetMB: recommendedWorkingSetMB,
            sysctlKey: key,
            isAppleSilicon: isAppleSilicon,
            operatingSystemVersion: ProcessInfo.processInfo.operatingSystemVersionString
        )
    }

    func helperStatus() -> PrivilegedHelperStatus {
        helperManager.status()
    }

    func prepareHelperIfNeeded() -> PrivilegedHelperStatus {
        helperManager.prepareIfNeeded()
    }

    func requestHelperInstallation() -> PrivilegedHelperStatus {
        helperManager.register()
    }

    func openHelperSettings() {
        helperManager.openSystemSettings()
    }

    func setLimitMB(_ limitMB: Int, using key: String) async throws {
        guard supportedKeys.contains(key) else {
            throw MemoryLimitServiceError.invalidKey
        }
        guard limitMB >= 0 else {
            throw MemoryLimitServiceError.invalidValue
        }
        guard helperManager.status().isEnabled else {
            throw MemoryLimitServiceError.helperUnavailable
        }

        try await helperManager.setLimitMB(limitMB, key: key)
    }

    private func sysctlInteger(named name: String) -> Int? {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size

        let result = name.withCString { namePointer in
            withUnsafeMutablePointer(to: &value) { valuePointer in
                sysctlbyname(namePointer, valuePointer, &size, nil, 0)
            }
        }

        guard result == 0 else {
            return nil
        }

        if size == MemoryLayout<UInt32>.size {
            return Int(UInt32(truncatingIfNeeded: value))
        }
        return Int(value)
    }
}

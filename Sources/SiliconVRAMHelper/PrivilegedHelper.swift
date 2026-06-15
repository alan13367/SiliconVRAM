import Darwin
import Foundation

final class PrivilegedHelper: NSObject, PrivilegedHelperProtocol {
    private let supportedKeys = [
        "iogpu.wired_limit_mb",
        "debug.iogpu.wired_limit"
    ]

    func setLimit(
        megabytes: Int,
        key: String,
        withReply reply: @escaping (Bool, String?) -> Void
    ) {
        guard supportedKeys.contains(key) else {
            reply(false, "Unsupported kernel control.")
            return
        }

        guard let totalMemoryMB = totalMemoryMB() else {
            reply(false, "Could not read total unified memory.")
            return
        }

        let maximumLimitMB = max(0, totalMemoryMB - 2 * 1_024)
        guard megabytes == 0 || (megabytes >= 1_024 && megabytes <= maximumLimitMB) else {
            reply(false, "The requested limit violates the 2 GB system reserve.")
            return
        }

        let process = Process()
        let standardOutput = Pipe()
        let standardError = Pipe()

        process.executableURL = URL(fileURLWithPath: "/usr/sbin/sysctl")
        process.arguments = ["-w", "\(key)=\(megabytes)"]
        process.standardOutput = standardOutput
        process.standardError = standardError

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            reply(false, error.localizedDescription)
            return
        }

        guard process.terminationStatus == 0 else {
            let data = standardError.fileHandleForReading.readDataToEndOfFile()
            let message = String(decoding: data, as: UTF8.self)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            reply(false, message)
            return
        }

        reply(true, nil)
    }

    private func totalMemoryMB() -> Int? {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        let result = sysctlbyname("hw.memsize", &value, &size, nil, 0)
        return result == 0 ? Int(value / 1_048_576) : nil
    }
}

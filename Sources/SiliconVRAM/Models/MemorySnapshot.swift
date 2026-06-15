import Foundation

struct MemorySnapshot: Equatable, Sendable {
    let totalMemoryMB: Int
    let configuredLimitMB: Int?
    let recommendedWorkingSetMB: Int?
    let sysctlKey: String?
    let isAppleSilicon: Bool
    let operatingSystemVersion: String

    var isSupported: Bool {
        isAppleSilicon && sysctlKey != nil && configuredLimitMB != nil
    }

    var usesSystemDefault: Bool {
        configuredLimitMB == 0
    }
}

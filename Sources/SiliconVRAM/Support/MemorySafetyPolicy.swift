import Foundation

struct MemorySafetyPolicy {
    static let reservedSystemMemoryMB = 2 * 1_024
    static let minimumCustomLimitMB = 1 * 1_024

    func maximumLimitMB(totalMemoryMB: Int) -> Int {
        max(0, totalMemoryMB - Self.reservedSystemMemoryMB)
    }

    func validate(limitMB: Int, totalMemoryMB: Int) throws {
        guard limitMB >= Self.minimumCustomLimitMB else {
            throw MemorySafetyPolicyError.belowMinimum
        }

        let maximum = maximumLimitMB(totalMemoryMB: totalMemoryMB)
        guard limitMB <= maximum else {
            throw MemorySafetyPolicyError.insufficientSystemReserve(
                requiredReserveMB: Self.reservedSystemMemoryMB
            )
        }
    }

    func presetsGB(maximumGB: Int) -> [Int] {
        guard maximumGB >= 1 else {
            return []
        }

        let candidates = [4, 8, 12, 16, 24, 32, 48, maximumGB]
        return Array(Set(candidates.filter { $0 >= 1 && $0 <= maximumGB })).sorted()
    }
}

enum MemorySafetyPolicyError: LocalizedError, Equatable {
    case belowMinimum
    case insufficientSystemReserve(requiredReserveMB: Int)

    var errorDescription: String? {
        switch self {
        case .belowMinimum:
            return "Choose a custom VRAM limit of at least 1 GB, or restore the system default."
        case .insufficientSystemReserve(let requiredReserveMB):
            return "That limit would leave less than \(MemoryFormatting.gibibytes(fromMB: requiredReserveMB)) for macOS."
        }
    }
}

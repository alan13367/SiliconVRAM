import XCTest
@testable import SiliconVRAM

final class MemorySafetyPolicyTests: XCTestCase {
    private let policy = MemorySafetyPolicy()

    func testSixteenGBMacAllowsFourteenGBMaximum() {
        XCTAssertEqual(
            policy.maximumLimitMB(totalMemoryMB: 16 * 1_024),
            14 * 1_024
        )
    }

    func testSixtyFourGBMacAllowsSixtyTwoGBMaximum() {
        XCTAssertEqual(
            policy.maximumLimitMB(totalMemoryMB: 64 * 1_024),
            62 * 1_024
        )
    }

    func testLimitAtMaximumIsValid() {
        XCTAssertNoThrow(
            try policy.validate(
                limitMB: 14 * 1_024,
                totalMemoryMB: 16 * 1_024
            )
        )
    }

    func testLimitAboveMaximumIsRejected() {
        XCTAssertThrowsError(
            try policy.validate(
                limitMB: 15 * 1_024,
                totalMemoryMB: 16 * 1_024
            )
        ) { error in
            XCTAssertEqual(
                error as? MemorySafetyPolicyError,
                .insufficientSystemReserve(requiredReserveMB: 2 * 1_024)
            )
        }
    }

    func testPresetListIncludesSafeMaximumWithoutDuplicates() {
        XCTAssertEqual(policy.presetsGB(maximumGB: 14), [4, 8, 12, 14])
    }
}

import XCTest
@testable import SiliconVRAM

@MainActor
final class MemoryAllocationStoreTests: XCTestCase {
    func testInitialLoadReadsWithoutWriting() async {
        let service = RecordingMemoryLimitService()
        let store = MemoryAllocationStore(service: service)

        await store.loadIfNeeded()

        XCTAssertEqual(service.readCount, 1)
        XCTAssertTrue(service.writes.isEmpty)
        XCTAssertEqual(store.snapshot?.configuredLimitMB, 0)
    }
}

private final class RecordingMemoryLimitService: MemoryLimitServicing {
    private(set) var readCount = 0
    private(set) var writes: [(limitMB: Int, key: String)] = []

    func readSnapshot() throws -> MemorySnapshot {
        readCount += 1
        return MemorySnapshot(
            totalMemoryMB: 16 * 1_024,
            configuredLimitMB: 0,
            recommendedWorkingSetMB: 12 * 1_024,
            sysctlKey: "iogpu.wired_limit_mb",
            isAppleSilicon: true,
            operatingSystemVersion: "Test macOS"
        )
    }

    func helperStatus() -> PrivilegedHelperStatus {
        .enabled
    }

    func prepareHelperIfNeeded() -> PrivilegedHelperStatus {
        .enabled
    }

    func requestHelperInstallation() -> PrivilegedHelperStatus {
        .enabled
    }

    func openHelperSettings() {}

    func setLimitMB(_ limitMB: Int, using key: String) async throws {
        writes.append((limitMB, key))
    }
}

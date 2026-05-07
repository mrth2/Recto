import XCTest
import simd
@testable import Recto

final class BaselineStoreTests: XCTestCase {
    func testSaveAndLoadRoundTrip() throws {
        let tempDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let store = BaselineStore(fileURL: tempDirectory.appendingPathComponent("baseline.json"))
        let baseline = BaselineProfile(
            id: UUID(),
            createdAt: .now,
            normalizedLandmarks: [.nose: SIMD2(0.0, 0.1)],
            captureQuality: 0.8,
            referenceShoulderWidth: 0.9
        )

        try store.save(baseline)
        let loaded = try store.load()

        XCTAssertEqual(loaded, baseline)
    }
}

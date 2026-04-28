import XCTest
@testable import Recto

final class VisionInferenceTests: XCTestCase {
    func testEmptyLandmarkSetReturnedWhenNoObservationsExist() async throws {
        let inference = VisionInference(processor: { _ in [] })

        let set = try await inference.detectLandmarks(in: .fixture(timestamp: 0.0))

        XCTAssertTrue(set.points.isEmpty)
    }
}

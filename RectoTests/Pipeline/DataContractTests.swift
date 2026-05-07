import XCTest
import simd
@testable import Recto

final class DataContractTests: XCTestCase {
    func testBaselineProfileRoundTripsThroughJSON() throws {
        let baseline = BaselineProfile(
            id: UUID(uuidString: "12345678-1234-1234-1234-1234567890AB")!,
            createdAt: Date(timeIntervalSince1970: 1_713_912_000),
            normalizedLandmarks: [.nose: SIMD2(0.0, 0.2), .leftShoulder: SIMD2(-0.4, -0.1), .rightShoulder: SIMD2(0.4, -0.1)],
            captureQuality: 0.91,
            referenceShoulderWidth: 0.8
        )

        let data = try JSONEncoder().encode(baseline)
        let decoded = try JSONDecoder().decode(BaselineProfile.self, from: data)

        XCTAssertEqual(decoded.referenceShoulderWidth, 0.8)
        XCTAssertEqual(decoded.captureQuality, 0.91)
        XCTAssertEqual(decoded.normalizedLandmarks[.nose], SIMD2(0.0, 0.2))
    }

    func testFixtureLoaderReturnsNamedFixture() throws {
        let fixture = try LandmarkFixtureLoader.load(named: "stillness")
        XCTAssertEqual(fixture.frames.count, 3)
        XCTAssertEqual(fixture.frames[0].points[.nose]?.confidence, 0.99)
    }
}

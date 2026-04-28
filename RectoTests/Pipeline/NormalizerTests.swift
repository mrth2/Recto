import XCTest
import simd
@testable import Recto

final class NormalizerTests: XCTestCase {
    func testNormalizeCentersByShoulderMidpointAndScalesByShoulderWidth() {
        let landmarks = LandmarkSet(
            timestamp: 1.0,
            points: [
                .leftShoulder: Landmark(position: SIMD2(2.0, 1.0), confidence: 1.0),
                .rightShoulder: Landmark(position: SIMD2(6.0, 1.0), confidence: 1.0),
                .nose: Landmark(position: SIMD2(4.0, 5.0), confidence: 1.0)
            ],
            frameConfidence: 1.0
        )

        let normalized = Normalizer.normalize(landmarks)

        XCTAssertEqual(normalized.shoulderWidth, 4.0, accuracy: 1e-9)
        XCTAssertEqual(normalized.points[.leftShoulder], SIMD2(-0.5, 0.0))
        XCTAssertEqual(normalized.points[.rightShoulder], SIMD2(0.5, 0.0))
        XCTAssertEqual(normalized.points[.nose], SIMD2(0.0, 1.0))
    }
}

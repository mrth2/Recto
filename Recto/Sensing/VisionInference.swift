import Foundation
import Vision

actor VisionInference {
    typealias Processor = @Sendable (Frame) throws -> [VNHumanBodyPoseObservation]

    private let processor: Processor

    init(processor: @escaping Processor = { _ in [] }) {
        self.processor = processor
    }

    func detectLandmarks(in frame: Frame) async throws -> LandmarkSet {
        let observations = try processor(frame)
        guard let observation = observations.first else {
            return LandmarkSet(timestamp: frame.timestamp, points: [:], frameConfidence: 0)
        }

        let recognized = try observation.recognizedPoints(.all)
        let points = recognized.reduce(into: [LandmarkID: Landmark]()) { partialResult, pair in
            guard let id = map(pair.key) else { return }
            partialResult[id] = Landmark(
                position: SIMD2(Double(pair.value.location.x), Double(pair.value.location.y)),
                confidence: Double(pair.value.confidence)
            )
        }
        let frameConfidence = points.values.map(\.confidence).reduce(0, +) / Double(max(points.count, 1))

        return LandmarkSet(timestamp: frame.timestamp, points: points, frameConfidence: frameConfidence)
    }

    private func map(_ point: VNHumanBodyPoseObservation.JointName) -> LandmarkID? {
        switch point {
        case .nose: return .nose
        case .leftEar: return .leftEar
        case .rightEar: return .rightEar
        case .leftShoulder: return .leftShoulder
        case .rightShoulder: return .rightShoulder
        case .neck: return .neck
        default: return nil
        }
    }
}

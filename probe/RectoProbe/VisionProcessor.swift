import AVFoundation
import CoreImage
import Foundation
import Vision

actor VisionProcessor {
    private let joints: [(vision: VNHumanBodyPoseObservation.JointName, signal: SignalLandmarkID)] = [
        (.nose, .nose),
        (.leftEye, .leftEye),
        (.rightEye, .rightEye),
        (.leftShoulder, .leftShoulder),
        (.rightShoulder, .rightShoulder),
        (.neck, .neck)
    ]

    func process(sampleBuffer: CMSampleBuffer) async -> [SignalLandmarkSample] {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .leftMirrored, options: [:])

        do {
            try handler.perform([request])
            guard let observation = request.results?.first else { return [] }
            let recognizedPoints = try observation.recognizedPoints(.all)
            let samples = joints.compactMap { joint -> SignalLandmarkSample? in
                guard let recognizedPoint = recognizedPoints[joint.vision] else { return nil }
                return SignalLandmarkSample(
                    id: joint.signal,
                    point: CGPoint(x: recognizedPoint.location.x, y: recognizedPoint.location.y),
                    confidence: recognizedPoint.confidence
                )
            }

            #if DEBUG
            let summary = samples.map { "\($0.id.rawValue)=\(String(format: "%.2f", $0.confidence))" }.joined(separator: " ")
            if !summary.isEmpty {
                print("Vision landmarks: \(summary)")
            }
            #endif

            return samples
        } catch {
            #if DEBUG
            print("Vision request failed: \(error.localizedDescription)")
            #endif
            return []
        }
    }
}

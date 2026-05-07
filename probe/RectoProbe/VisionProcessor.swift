import AVFoundation
import CoreImage
import Foundation
import Vision

actor VisionProcessor {
    private let joints: [VNHumanBodyPoseObservation.JointName] = [
        .nose,
        .leftEye,
        .rightEye,
        .leftShoulder,
        .rightShoulder,
        .neck
    ]

    func process(sampleBuffer: CMSampleBuffer) async -> [LandmarkSample] {
        let request = VNDetectHumanBodyPoseRequest()
        let handler = VNImageRequestHandler(cmSampleBuffer: sampleBuffer, orientation: .leftMirrored, options: [:])

        do {
            try handler.perform([request])
            guard let observation = request.results?.first else { return [] }
            let recognizedPoints = try observation.recognizedPoints(.all)
            let samples = joints.compactMap { joint -> LandmarkSample? in
                guard let recognizedPoint = recognizedPoints[joint] else { return nil }
                return LandmarkSample(
                    joint: joint,
                    point: CGPoint(x: recognizedPoint.location.x, y: recognizedPoint.location.y),
                    confidence: recognizedPoint.confidence
                )
            }

            #if DEBUG
            let summary = samples.map { "\($0.joint.rawValue)=\(String(format: "%.2f", $0.confidence))" }.joined(separator: " ")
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

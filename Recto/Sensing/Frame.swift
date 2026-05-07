import CoreVideo
import Foundation

struct Frame: @unchecked Sendable {
    let pixelBuffer: CVPixelBuffer
    let timestamp: TimeInterval

#if DEBUG
    static func fixture(timestamp: TimeInterval) -> Frame {
        let attributes = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true,
        ] as CFDictionary
        var buffer: CVPixelBuffer?
        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            2,
            2,
            kCVPixelFormatType_32BGRA,
            attributes,
            &buffer
        )

        guard status == kCVReturnSuccess, let pixelBuffer = buffer else {
            fatalError("Frame.fixture failed to create CVPixelBuffer (status: \(status))")
        }

        return Frame(pixelBuffer: pixelBuffer, timestamp: timestamp)
    }
#endif
}

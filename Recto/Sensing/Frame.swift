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
        CVPixelBufferCreate(kCFAllocatorDefault, 2, 2, kCVPixelFormatType_32BGRA, attributes, &buffer)
        return Frame(pixelBuffer: buffer!, timestamp: timestamp)
    }
#endif
}

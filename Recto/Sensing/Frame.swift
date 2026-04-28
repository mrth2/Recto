import CoreVideo
import Foundation

struct Frame: @unchecked Sendable {
    let pixelBuffer: CVPixelBuffer
    let timestamp: TimeInterval
}

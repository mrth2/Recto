import AVFoundation
import Foundation

actor CaptureSession {
    private var continuation: AsyncStream<Frame>.Continuation?

    func frames() -> AsyncStream<Frame> {
        AsyncStream { continuation in
            self.continuation = continuation
        }
    }

    func yield(_ frame: Frame) {
        continuation?.yield(frame)
    }

    func stop() {
        continuation?.finish()
        continuation = nil
    }
}

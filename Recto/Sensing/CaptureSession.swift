import AVFoundation
import Foundation

actor CaptureSession {
    private var continuation: AsyncStream<Frame>.Continuation?
    private var continuationID: UUID?

    func frames() -> AsyncStream<Frame> {
        AsyncStream { continuation in
            self.continuation?.finish()
            let id = UUID()
            self.continuation = continuation
            self.continuationID = id

            continuation.onTermination = { [id] _ in
                Task {
                    await self.clearContinuationIfCurrent(id)
                }
            }
        }
    }

    func yield(_ frame: Frame) {
        continuation?.yield(frame)
    }

    func stop() {
        continuation?.finish()
        continuation = nil
        continuationID = nil
    }

    private func clearContinuationIfCurrent(_ id: UUID) {
        guard continuationID == id else { return }
        continuation = nil
        continuationID = nil
    }
}

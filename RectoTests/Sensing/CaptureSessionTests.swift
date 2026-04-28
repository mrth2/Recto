import XCTest
@testable import Recto

final class CaptureSessionTests: XCTestCase {
    func testReplacingFrameStreamFinishesPreviousSubscriber() async {
        let session = CaptureSession()
        let firstStream = await session.frames()
        var firstIterator = firstStream.makeAsyncIterator()

        _ = await session.frames()

        let firstStreamFinished = expectation(description: "first stream finished")
        Task {
            let next = await firstIterator.next()
            XCTAssertNil(next)
            firstStreamFinished.fulfill()
        }

        await fulfillment(of: [firstStreamFinished], timeout: 1.0)
    }

    func testReplacingStreamDoesNotClearNewContinuationOnPreviousTermination() async {
        let session = CaptureSession()
        let firstStream = await session.frames()
        var firstIterator = firstStream.makeAsyncIterator()

        let secondStream = await session.frames()
        var secondIterator = secondStream.makeAsyncIterator()

        let firstStreamFinished = expectation(description: "first stream finished")
        Task {
            let next = await firstIterator.next()
            XCTAssertNil(next)
            firstStreamFinished.fulfill()
        }
        await fulfillment(of: [firstStreamFinished], timeout: 1.0)

        let frame = Frame.fixture(timestamp: 42.0)
        let secondStreamReceivesFrame = expectation(description: "second stream receives frame")
        Task {
            let next = await secondIterator.next()
            XCTAssertEqual(next?.timestamp, frame.timestamp)
            secondStreamReceivesFrame.fulfill()
        }

        await session.yield(frame)
        await fulfillment(of: [secondStreamReceivesFrame], timeout: 1.0)
    }

    func testStopFinishesFrameStream() async {
        let session = CaptureSession()
        let stream = await session.frames()

        await session.stop()

        var iterator = stream.makeAsyncIterator()
        let next = await iterator.next()

        XCTAssertNil(next)
    }
}

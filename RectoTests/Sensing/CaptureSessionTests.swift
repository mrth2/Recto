import XCTest
@testable import Recto

final class CaptureSessionTests: XCTestCase {
    func testStopFinishesFrameStream() async {
        let session = CaptureSession()
        let stream = await session.frames()

        await session.stop()

        var iterator = stream.makeAsyncIterator()
        let next = await iterator.next()

        XCTAssertNil(next)
    }
}

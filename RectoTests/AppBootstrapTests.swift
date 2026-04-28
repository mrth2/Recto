import XCTest
@testable import Recto

final class AppBootstrapTests: XCTestCase {
    func testMenuBarIconStateDeclaresFiveVisualStates() {
        XCTAssertEqual(MenuBarIconState.allCases, [.inactive, .good, .warning, .critical, .lowConfidence])
    }
}

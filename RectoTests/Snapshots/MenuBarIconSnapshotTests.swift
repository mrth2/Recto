import SnapshotTesting
import SwiftUI
import XCTest
@testable import Recto

final class MenuBarIconSnapshotTests: XCTestCase {
    @MainActor
    func testLowConfidenceIcon() {
        let view = MenuBarIconView(state: .lowConfidence)
        let hostingView = NSHostingView(rootView: view.frame(width: 22, height: 22))
        hostingView.frame = NSRect(x: 0, y: 0, width: 22, height: 22)
        hostingView.layoutSubtreeIfNeeded()
        assertSnapshot(of: hostingView, as: .image(size: hostingView.frame.size))
    }
}

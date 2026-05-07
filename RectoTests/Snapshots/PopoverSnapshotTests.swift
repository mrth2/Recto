import SnapshotTesting
import SwiftUI
import XCTest
@testable import Recto

final class PopoverSnapshotTests: XCTestCase {
    @MainActor
    func testPausedPopover() {
        let snapshot = MonitoringSnapshot(
            state: .paused(autoResumeAt: Date(timeIntervalSince1970: 1_713_913_800)),
            metrics: DriftMetrics(timestamp: 0.0, driftPercent: 12.0, headAngleDegrees: -2.0, confidence: .medium, tier: .subtle),
            baseline: BaselineSummary(createdAt: .now, captureQuality: 0.9),
            pauseRemaining: 120.0
        )
        let view = PopoverView(snapshot: snapshot, versionString: "0.1.0", onSetBaseline: {}, onPauseToggle: {}, onSettings: {}, onFixCamera: nil)
        let hostingView = NSHostingView(rootView: view.frame(width: 320))
        hostingView.frame = NSRect(x: 0, y: 0, width: 320, height: 220)
        hostingView.layoutSubtreeIfNeeded()
        assertSnapshot(of: hostingView, as: .image(size: hostingView.frame.size))
    }
}

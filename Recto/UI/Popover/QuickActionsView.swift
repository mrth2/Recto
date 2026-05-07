import SwiftUI

struct QuickActionsView: View {
    let snapshot: MonitoringSnapshot
    let onSetBaseline: () -> Void
    let onPauseToggle: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button("SET BASELINE", action: onSetBaseline)
            Button(isPaused ? "RESUME" : "PAUSE", action: onPauseToggle)
            Button("SETTINGS", action: onSettings)
        }
        .buttonStyle(.borderless)
        .font(.system(.footnote, design: .monospaced))
    }

    private var isPaused: Bool {
        if case .paused = snapshot.state {
            return true
        }
        return false
    }
}

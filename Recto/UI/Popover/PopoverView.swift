import SwiftUI

struct PopoverView: View {
    let snapshot: MonitoringSnapshot
    let versionString: String
    let onSetBaseline: () -> Void
    let onPauseToggle: () -> Void
    let onSettings: () -> Void
    let onFixCamera: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("RECTO")
                Spacer()
                Text(versionString)
            }
            .font(.system(.body, design: .monospaced))

            MetricsView(snapshot: snapshot)
            StatusMeterView(snapshot: snapshot)
            QuickActionsView(
                snapshot: snapshot,
                onSetBaseline: onSetBaseline,
                onPauseToggle: onPauseToggle,
                onSettings: onSettings
            )

            if case .permissionFailed = snapshot.state, let onFixCamera {
                Button("Camera access required -> Fix", action: onFixCamera)
            } else if case .paused = snapshot.state, snapshot.pauseRemaining != nil {
                Text("Auto-resume in \(formattedPauseCountdown)")
            }
        }
        .padding(16)
        .frame(width: 320)
        .background(Theme.background)
        .foregroundStyle(Theme.foreground)
    }

    private var formattedPauseCountdown: String {
        let sanitizedSeconds = Int(ceil(min(max(snapshot.pauseRemaining ?? 0.0, 0.0), 3_599.0)))
        let minutes = sanitizedSeconds / 60
        let seconds = sanitizedSeconds % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

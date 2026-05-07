import SwiftUI

struct MetricsView: View {
    let snapshot: MonitoringSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(snapshot.metrics.map { String(format: "%.0f%%", $0.driftPercent) } ?? "--")
                .font(.system(size: 40, weight: .medium, design: .monospaced))
            Text(snapshot.metrics.map { String(format: "%+.1f°", $0.headAngleDegrees) } ?? "--")
                .font(.system(.title3, design: .monospaced))
            Text("Signal: \((snapshot.metrics?.confidence.rawValue ?? "low").capitalized)")
                .font(.system(.footnote, design: .monospaced))
        }
    }
}

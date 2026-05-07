import SwiftUI

struct StatusMeterView: View {
    let snapshot: MonitoringSnapshot

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Rectangle().fill(Theme.foreground.opacity(0.2)).frame(height: 8)
                ForEach([5.0, 15.0, 30.0], id: \.self) { mark in
                    Rectangle()
                        .fill(Theme.foreground.opacity(0.5))
                        .frame(width: 1, height: 14)
                        .offset(x: geometry.size.width * (mark / 50.0))
                }
                Rectangle()
                    .fill(Theme.accent)
                    .frame(width: 1, height: 18)
                    .offset(x: geometry.size.width * CGFloat(clampedDriftPercent / 50.0))
            }
        }
        .frame(height: 18)
    }

    private var clampedDriftPercent: Double {
        let driftPercent = snapshot.metrics?.driftPercent ?? 0.0
        return min(max(driftPercent, 0.0), 50.0)
    }
}

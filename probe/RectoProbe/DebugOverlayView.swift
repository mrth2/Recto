#if DEBUG
import SwiftUI

struct DebugOverlayView: View {
    let landmarks: [SignalLandmarkSample]

    var body: some View {
        GeometryReader { geometry in
            Canvas { context, size in
                for landmark in landmarks {
                    let point = CGPoint(
                        x: landmark.point.x * size.width,
                        y: (1 - landmark.point.y) * size.height
                    )
                    let radius: CGFloat = landmark.confidence >= 0.75 ? 5 : 3
                    let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(.green))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
#endif

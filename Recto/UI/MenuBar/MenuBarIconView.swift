import SwiftUI

struct MenuBarIconView: View {
    let state: MenuBarIconState

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 2, dy: 2)
            let path = Path(rect)
            let strokeStyle = StrokeStyle(lineWidth: 1, dash: state == .lowConfidence ? [2, 2] : [])
            context.stroke(path, with: .color(color.opacity(state == .lowConfidence ? 0.5 : 1.0)), style: strokeStyle)
            let markerX = rect.minX + (rect.width * markerPosition)
            context.stroke(Path(CGRect(x: markerX, y: rect.minY, width: 1, height: rect.height)), with: .color(color))
        }
        .frame(width: 18, height: 18)
    }

    private var color: Color {
        switch state {
        case .inactive:
            return Theme.foreground.opacity(0.6)
        case .good:
            return Theme.accent
        case .warning:
            return Theme.warning
        case .critical:
            return Theme.critical
        case .lowConfidence:
            return Theme.foreground
        }
    }

    private var markerPosition: CGFloat {
        switch state {
        case .inactive:
            return 0.0
        case .good:
            return 0.2
        case .warning:
            return 0.6
        case .critical:
            return 0.9
        case .lowConfidence:
            return 0.5
        }
    }
}

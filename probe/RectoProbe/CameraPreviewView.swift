import AppKit
import AVFoundation
import SwiftUI

struct CameraPreviewView: NSViewRepresentable {
    let session: AVCaptureSession?
    let landmarks: [SignalLandmarkSample]

    func makeNSView(context: Context) -> PreviewContainerView {
        let view = PreviewContainerView()
        view.previewLayer.videoGravity = .resizeAspectFill
        view.previewLayer.session = session
        view.landmarks = landmarks
        return view
    }

    func updateNSView(_ nsView: PreviewContainerView, context: Context) {
        nsView.previewLayer.session = session
        nsView.landmarks = landmarks
    }
}

final class PreviewContainerView: NSView {
    override var wantsUpdateLayer: Bool { true }
    let previewLayer = AVCaptureVideoPreviewLayer()
    private let overlayLayer = CAShapeLayer()

    var landmarks: [SignalLandmarkSample] = [] {
        didSet {
            updateOverlayPath()
        }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = CALayer()
        layer?.addSublayer(previewLayer)
        overlayLayer.fillColor = NSColor.systemGreen.cgColor
        layer?.addSublayer(overlayLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        previewLayer.frame = bounds
        overlayLayer.frame = bounds
        updateOverlayPath()
    }

    private func updateOverlayPath() {
        guard !bounds.isEmpty else {
            overlayLayer.path = nil
            return
        }

        let path = CGMutablePath()
        for landmark in landmarks {
            let devicePoint = CGPoint(x: landmark.point.x, y: landmark.point.y)
            let layerPoint = previewLayer.layerPointConverted(fromCaptureDevicePoint: devicePoint)
            let radius: CGFloat = landmark.confidence >= 0.75 ? 5 : 3
            let rect = CGRect(
                x: layerPoint.x - radius,
                y: layerPoint.y - radius,
                width: radius * 2,
                height: radius * 2
            )
            path.addEllipse(in: rect)
        }

        CATransaction.begin()
        CATransaction.setDisableActions(true)
        overlayLayer.path = path
        CATransaction.commit()
    }
}

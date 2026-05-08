import AVFoundation
import AppKit
import SwiftUI

struct CameraPreviewView: NSViewRepresentable {
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeNSView(context: Context) -> NSView {
        let view = PreviewHostView(frame: .zero)
        view.previewLayer.session = context.coordinator.session
        context.coordinator.start()
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        guard let view = nsView as? PreviewHostView else { return }
        if view.previewLayer.session !== context.coordinator.session {
            view.previewLayer.session = context.coordinator.session
        }
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.stop()
    }

    final class Coordinator: @unchecked Sendable {
        let session = AVCaptureSession()
        private let queue = DispatchQueue(label: "com.recto.app.camera-preview", qos: .userInitiated)
        private var configured = false

        func start() {
            queue.async {
                self.configureIfNeeded()
                guard !self.session.isRunning else { return }
                self.session.startRunning()
            }
        }

        func stop() {
            queue.async {
                guard self.session.isRunning else { return }
                self.session.stopRunning()
            }
        }

        private func configureIfNeeded() {
            guard !configured else { return }
            configured = true

            session.beginConfiguration()
            session.sessionPreset = .high

            defer { session.commitConfiguration() }

            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input)
            else {
                return
            }

            session.addInput(input)
        }
    }
}

private final class PreviewHostView: NSView {
    let previewLayer = AVCaptureVideoPreviewLayer()

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer = CALayer()
        previewLayer.videoGravity = .resizeAspectFill
        layer?.addSublayer(previewLayer)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layout() {
        super.layout()
        previewLayer.frame = bounds
    }
}

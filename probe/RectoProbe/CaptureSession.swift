import AVFoundation
import Foundation
import QuartzCore

enum CaptureSessionError: LocalizedError {
    case frontCameraUnavailable
    case cameraInputUnavailable
    case videoOutputUnavailable
    case configurationFailed

    var errorDescription: String? {
        switch self {
        case .frontCameraUnavailable:
            return "Front camera unavailable"
        case .cameraInputUnavailable, .videoOutputUnavailable, .configurationFailed:
            return "Camera setup failed"
        }
    }
}

actor CaptureSession {
    private let session = AVCaptureSession()
    private var sampleDelegate: SampleBufferDelegate?
    private var isConfigured = false

    func configure(frameHandler: @escaping @Sendable (CMSampleBuffer, @escaping @Sendable () -> Void) -> Void) throws -> AVCaptureSession {
        if isConfigured { return session }

        session.beginConfiguration()
        session.sessionPreset = .vga640x480

        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external],
            mediaType: .video,
            position: .unspecified
        )

        let preferredFront = discovery.devices.first { $0.position == .front }
        let camera = preferredFront
            ?? discovery.devices.first
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .unspecified)
            ?? AVCaptureDevice.default(for: .video)

        guard let camera else {
            session.commitConfiguration()
            throw CaptureSessionError.frontCameraUnavailable
        }

        #if DEBUG
        print("CaptureSession selected camera: \(camera.localizedName) [\(camera.uniqueID)] position=\(camera.position.rawValue)")
        #endif

        guard let input = try? AVCaptureDeviceInput(device: camera), session.canAddInput(input) else {
            session.commitConfiguration()
            throw CaptureSessionError.cameraInputUnavailable
        }
        session.addInput(input)

        let output = AVCaptureVideoDataOutput()
        output.alwaysDiscardsLateVideoFrames = true
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]

        guard session.canAddOutput(output) else {
            session.commitConfiguration()
            throw CaptureSessionError.videoOutputUnavailable
        }

        let delegate = SampleBufferDelegate(frameHandler: frameHandler)
        output.setSampleBufferDelegate(delegate, queue: delegate.queue)
        session.addOutput(output)
        sampleDelegate = delegate

        session.commitConfiguration()
        isConfigured = true
        return session
    }

    func start() {
        guard isConfigured, !session.isRunning else { return }
        session.startRunning()
    }

    func stop() {
        guard session.isRunning else { return }
        session.stopRunning()
    }
}

final class SampleBufferDelegate: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    let queue = DispatchQueue(label: "com.recto.probe.capture-samples")
    private let minimumInterval: TimeInterval = 1.0 / 12.0
    private let frameHandler: @Sendable (CMSampleBuffer, @escaping @Sendable () -> Void) -> Void
    private var lastAcceptedAt: CFTimeInterval = 0
    private var isVisionBusy = false

    init(frameHandler: @escaping @Sendable (CMSampleBuffer, @escaping @Sendable () -> Void) -> Void) {
        self.frameHandler = frameHandler
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        let now = CACurrentMediaTime()
        guard now - lastAcceptedAt >= minimumInterval else { return }
        guard !isVisionBusy else { return }

        lastAcceptedAt = now
        isVisionBusy = true
        frameHandler(sampleBuffer) { [weak self] in
            self?.queue.async {
                self?.isVisionBusy = false
            }
        }
    }
}

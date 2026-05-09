import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = ProbeViewModel()

    var body: some View {
        ZStack {
            Color.black

            CameraPreviewView(
                session: viewModel.previewSession,
                landmarks: viewModel.rawLandmarks
            )
                .frame(maxWidth: CGFloat.infinity, maxHeight: CGFloat.infinity)

            VStack {
                Spacer()

                VStack(spacing: 8) {
                    Text(viewModel.driftText)
                        .font(.system(size: 48, weight: .bold, design: .monospaced))
                        .foregroundColor(viewModel.hasBaseline ? .white : .gray)

                    Text(viewModel.confidenceText)
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundColor(.white.opacity(0.7))

                    if let status = viewModel.statusMessage {
                        Text(status)
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundColor(.yellow)
                    }

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundColor(.red)
                    }

                    Button("Set Baseline") {
                        viewModel.setBaseline()
                    }
                    .disabled(!viewModel.canSetBaseline)
                    .padding(.top, 4)
                }
                .padding(20)
                .background(.ultraThinMaterial)
                .cornerRadius(12)
                .padding(.bottom, 24)
            }
        }
        .frame(width: 800, height: 600)
        .task {
            viewModel.start()
        }
    }
}

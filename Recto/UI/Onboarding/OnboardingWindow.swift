import SwiftUI

struct OnboardingWindow: View {
    @StateObject var viewModel: OnboardingViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if viewModel.step == 1 {
                Text("RECTO - Posture Drift Calibration.")
                Text("RECTO measures drift from your saved baseline. It behaves like an instrument, not a coach.")
                Button("CONTINUE") {
                    viewModel.step = 2
                }
            } else if viewModel.step == 2 {
                Text("ON-DEVICE VISION.")
                Text("Camera frames are processed in memory and discarded immediately. No video, images, or biometric data are stored or transmitted.")
                HStack {
                    Button("BACK") {
                        viewModel.step = 1
                    }
                    Button("CONTINUE") {
                        viewModel.step = 3
                    }
                }
            } else {
                Text("Camera access.")
                Text("RECTO can't measure drift without seeing your posture. macOS will ask next.")
                HStack {
                    Button("BACK") {
                        viewModel.step = 2
                    }
                    Button("GRANT ACCESS") {
                        Task {
                            await viewModel.requestCameraAccess()
                        }
                    }
                }
            }
        }
        .padding(24)
        .frame(width: 600, height: 420)
    }
}

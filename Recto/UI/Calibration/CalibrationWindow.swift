import SwiftUI

struct CalibrationWindow: View {
    @ObservedObject var viewModel: CalibrationViewModel

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                CameraPreviewView()
                LandmarkOverlayView(points: [:])
            }

            VStack(alignment: .leading, spacing: 12) {
                Text("Signal: High / Medium / Low")
                Text(viewModel.statusText)

                if viewModel.shouldShowTips {
                    Text("Better lighting\nFrame face + shoulders\nRemove occluding headphones\nSit about 50 cm from camera")
                }

                Spacer()

                HStack {
                    Button("CANCEL") {}
                    Button("RETRY") {}
                }
            }
        }
        .padding(24)
        .frame(width: 720, height: 520)
    }
}

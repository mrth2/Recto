import SwiftUI

struct PermissionRecoveryWindow: View {
    let onOpenSystemSettings: () -> Void
    let onQuit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Camera access required.")
            Text("RECTO measures posture drift using the camera. All processing is on-device; no frames are stored. Grant camera access to enable monitoring.")
            HStack {
                Button("OPEN SYSTEM SETTINGS", action: onOpenSystemSettings)
                Button("QUIT RECTO", action: onQuit)
            }
        }
        .padding(24)
        .frame(width: 520, height: 360)
    }
}

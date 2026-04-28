import Foundation

@MainActor
final class OnboardingViewModel: ObservableObject {
    enum Destination: Equatable {
        case onboarding
        case calibration
        case permissionRecovery
    }

    @Published var step = 1
    @Published private(set) var destination: Destination = .onboarding

    private let requestAccess: () async -> Bool

    init(requestAccess: @escaping () async -> Bool) {
        self.requestAccess = requestAccess
    }

    func requestCameraAccess() async {
        destination = await requestAccess() ? .calibration : .permissionRecovery
    }
}

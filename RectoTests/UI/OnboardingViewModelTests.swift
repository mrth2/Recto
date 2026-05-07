import XCTest
@testable import Recto

final class OnboardingViewModelTests: XCTestCase {
    @MainActor
    func testGrantAccessTransitionsToCalibration() async {
        let viewModel = OnboardingViewModel(requestAccess: { true })

        await viewModel.requestCameraAccess()

        XCTAssertEqual(viewModel.destination, .calibration)
    }

    @MainActor
    func testDenyAccessTransitionsToPermissionRecovery() async {
        let viewModel = OnboardingViewModel(requestAccess: { false })

        await viewModel.requestCameraAccess()

        XCTAssertEqual(viewModel.destination, .permissionRecovery)
    }
}

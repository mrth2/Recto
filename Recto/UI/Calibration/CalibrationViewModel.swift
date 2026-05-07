import Foundation

@MainActor
final class CalibrationViewModel: ObservableObject {
    @Published private(set) var statusText = "Hold still..."
    @Published private(set) var shouldShowTips = false

    private let now: () -> Date
    private var lowConfidenceStartedAt: Date?

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    func record(confidence: Confidence) {
        switch confidence {
        case .high, .medium:
            lowConfidenceStartedAt = nil
            shouldShowTips = false
        case .low:
            lowConfidenceStartedAt = lowConfidenceStartedAt ?? now()
            if let lowConfidenceStartedAt {
                shouldShowTips = now().timeIntervalSince(lowConfidenceStartedAt) >= 8.0
            }
        }
    }
}

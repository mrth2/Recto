import Foundation

struct Smoother: Sendable {
    private let alpha: Double
    private var currentValue: Double

    init(alpha: Double = 0.35, initialValue: Double = 0.0) {
        precondition(alpha > 0.0 && alpha <= 1.0, "alpha must be in (0, 1]")
        self.alpha = alpha
        currentValue = initialValue
    }

    mutating func apply(driftPercent: Double) -> Double {
        currentValue = (alpha * driftPercent) + ((1.0 - alpha) * currentValue)
        return currentValue
    }

    mutating func reset(to value: Double = 0.0) {
        currentValue = value
    }
}

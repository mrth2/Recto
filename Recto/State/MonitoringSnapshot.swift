import Foundation

struct BaselineSummary: Sendable, Equatable {
    let createdAt: Date
    let captureQuality: Double
}

struct MonitoringSnapshot: Sendable, Equatable {
    let state: MonitoringState
    let metrics: DriftMetrics?
    let baseline: BaselineSummary?
    let pauseRemaining: TimeInterval?
}

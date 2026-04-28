import Foundation

actor MonitoringStateMachine {
    private let now: () -> Date
    private var state: MonitoringState = .inactive
    private var metrics: DriftMetrics?
    private var baseline: BaselineSummary?
    private var continuation: AsyncStream<MonitoringSnapshot>.Continuation?

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    func stream() -> AsyncStream<MonitoringSnapshot> {
        AsyncStream { continuation in
            self.continuation = continuation
            continuation.yield(snapshot())
        }
    }

    func currentSnapshot() -> MonitoringSnapshot {
        snapshot()
    }

    func setBaseline(_ profile: BaselineProfile) {
        baseline = BaselineSummary(createdAt: profile.createdAt, captureQuality: profile.captureQuality)
        state = .inactive
        publish()
    }

    func startMonitoring() {
        state = .monitoring
        publish()
    }

    func update(metrics: DriftMetrics) {
        self.metrics = metrics
        state = .monitoring
        publish()
    }

    func pause(forMinutes minutes: Int) {
        let resumeDate = minutes == 0 ? nil : now().addingTimeInterval(Double(minutes) * 60.0)
        state = .paused(autoResumeAt: resumeDate)
        publish()
    }

    func failPermission() {
        metrics = nil
        state = .permissionFailed
        publish()
    }

    private func snapshot() -> MonitoringSnapshot {
        let pauseRemaining: TimeInterval?
        if case let .paused(autoResumeAt) = state, let autoResumeAt {
            pauseRemaining = autoResumeAt.timeIntervalSince(now())
        } else {
            pauseRemaining = nil
        }

        return MonitoringSnapshot(state: state, metrics: metrics, baseline: baseline, pauseRemaining: pauseRemaining)
    }

    private func publish() {
        continuation?.yield(snapshot())
    }
}

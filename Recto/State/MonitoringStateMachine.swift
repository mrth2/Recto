import Foundation

actor MonitoringStateMachine {
    private let now: () -> Date
    private var state: MonitoringState = .inactive
    private var metrics: DriftMetrics?
    private var baseline: BaselineSummary?
    private var continuations: [UUID: AsyncStream<MonitoringSnapshot>.Continuation] = [:]

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    func stream() -> AsyncStream<MonitoringSnapshot> {
        AsyncStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let id = UUID()
            self.continuations[id] = continuation
            continuation.onTermination = { [id] _ in
                Task { await self.removeContinuation(id: id) }
            }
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
        let clampedMinutes = max(0, minutes)
        let resumeDate = clampedMinutes == 0 ? nil : now().addingTimeInterval(Double(clampedMinutes) * 60.0)
        state = .paused(autoResumeAt: resumeDate)
        publish()
    }

    func failPermission() {
        metrics = nil
        state = .permissionFailed
        publish()
    }

    func recoverPermissionFailureIfNeeded() {
        guard state == .permissionFailed else {
            return
        }

        state = .inactive
        publish()
    }

    private func snapshot() -> MonitoringSnapshot {
        let pauseRemaining: TimeInterval?
        if case let .paused(autoResumeAt) = state, let autoResumeAt {
            pauseRemaining = max(0, autoResumeAt.timeIntervalSince(now()))
        } else {
            pauseRemaining = nil
        }

        return MonitoringSnapshot(state: state, metrics: metrics, baseline: baseline, pauseRemaining: pauseRemaining)
    }

    private func publish() {
        let current = snapshot()
        for continuation in continuations.values {
            continuation.yield(current)
        }
    }

    private func removeContinuation(id: UUID) {
        continuations[id] = nil
    }
}

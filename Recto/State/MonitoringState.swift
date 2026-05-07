import Foundation

enum MonitoringState: Sendable, Equatable {
    case inactive
    case calibrating
    case monitoring
    case paused(autoResumeAt: Date?)
    case permissionFailed
}

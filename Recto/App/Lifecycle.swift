import AppKit
import Foundation

@MainActor
final class Lifecycle: NSObject {
    var onForeground: () -> Void = {}

    func start(notificationCenter: NotificationCenter = .default) {
        notificationCenter.removeObserver(self, name: NSApplication.didBecomeActiveNotification, object: nil)
        notificationCenter.addObserver(
            self,
            selector: #selector(handleDidBecomeActive),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )
    }

    @objc private func handleDidBecomeActive() {
        onForeground()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

import AppKit
import Foundation

@MainActor
final class Lifecycle: NSObject {
    var onForeground: () -> Void = {}
    private weak var observerCenter: NotificationCenter?

    func start(notificationCenter: NotificationCenter = .default) {
        observerCenter = notificationCenter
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
        observerCenter?.removeObserver(self)
    }
}

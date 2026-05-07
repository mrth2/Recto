import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let lifecycle = Lifecycle()
    private let stateMachine = MonitoringStateMachine()
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem?.button?.target = self
        statusItem?.button?.action = #selector(togglePopover)
        statusItem?.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        statusItem?.button?.image = NSImage(systemSymbolName: "line.3.horizontal", accessibilityDescription: "RECTO")

        lifecycle.onForeground = { [weak self] in
            Task {
                let permissionStatus = CameraPermission.status()

                guard permissionStatus != .denied else {
                    await self?.stateMachine.failPermission()
                    return
                }

                await self?.stateMachine.recoverPermissionFailureIfNeeded()
            }
        }
        lifecycle.start()
    }

    @objc private func togglePopover() {
        Task { @MainActor in
            if popover.isShown {
                popover.performClose(nil)
                return
            }

            let snapshot = await stateMachine.currentSnapshot()

            popover.contentViewController = NSHostingController(
                rootView: PopoverView(
                    snapshot: snapshot,
                    versionString: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0",
                    onSetBaseline: {},
                    onPauseToggle: {},
                    onSettings: { NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil) },
                    onFixCamera: { NSWorkspace.shared.open(CameraPermission.systemSettingsURL) }
                )
            )

            if let button = statusItem?.button {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }
}

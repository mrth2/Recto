import AppKit
import OSLog
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let lifecycle = Lifecycle()
    private let stateMachine = MonitoringStateMachine()
    private let calibrationViewModel = CalibrationViewModel()
    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private var calibrationWindowController: NSWindowController?
    private var settingsWindowController: NSWindowController?
    private let baselineStore = BaselineStore()
    private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.recto.app", category: "AppDelegate")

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
            logger.info("togglePopover invoked. isShown=\(self.popover.isShown)")

            if popover.isShown {
                popover.performClose(nil)
                return
            }

            await refreshPopoverContent()

            if let button = statusItem?.button {
                popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            }
        }
    }

    private func refreshPopoverContent() async {
        let snapshot = await stateMachine.currentSnapshot()
        logger.info("Refreshing popover. state=\(String(describing: snapshot.state)) hasBaseline=\(snapshot.baseline != nil)")

        popover.contentViewController = NSHostingController(
            rootView: PopoverView(
                snapshot: snapshot,
                versionString: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.1.0",
                onSetBaseline: { self.handleSetBaseline() },
                onPauseToggle: { self.handlePauseToggle() },
                onSettings: { self.openSettingsWindow() },
                onFixCamera: { NSWorkspace.shared.open(CameraPermission.systemSettingsURL) }
            )
        )
    }

    private func handleSetBaseline() {
        Task { @MainActor in
            logger.info("Set Baseline tapped")
            let permissionStatus = CameraPermission.status()
            logger.info("Camera permission status before request: \(String(describing: permissionStatus))")

            if permissionStatus == .notDetermined {
                let granted = await CameraPermission.requestAccess()
                logger.info("Camera access prompt completed. granted=\(granted)")
                guard granted else {
                    logger.error("Camera access denied from prompt")
                    await stateMachine.failPermission()
                    await refreshPopoverContent()
                    return
                }
            } else if permissionStatus != .authorized {
                logger.error("Camera access unavailable. status=\(String(describing: permissionStatus))")
                await stateMachine.failPermission()
                await refreshPopoverContent()
                return
            }

            let baseline: BaselineProfile
            do {
                baseline = try baselineStore.load()
                logger.info("Loaded existing baseline id=\(baseline.id.uuidString, privacy: .public)")
            } catch {
                logger.info("No existing baseline found. Creating placeholder baseline")
                baseline = makePlaceholderBaseline()
                do {
                    try baselineStore.save(baseline)
                    logger.info("Saved placeholder baseline id=\(baseline.id.uuidString, privacy: .public)")
                } catch {
                    logger.error("Failed to save placeholder baseline: \(error.localizedDescription, privacy: .public)")
                }
            }

            await stateMachine.setBaseline(baseline)
            await stateMachine.startMonitoring()
            logger.info("State machine updated: setBaseline + startMonitoring")
            presentCalibrationWindow()
            await refreshPopoverContent()
        }
    }

    private func handlePauseToggle() {
        Task { @MainActor in
            logger.info("Pause/Resume tapped")
            let snapshot = await stateMachine.currentSnapshot()
            logger.info("Current state before pause toggle: \(String(describing: snapshot.state))")

            if case .paused = snapshot.state {
                await stateMachine.startMonitoring()
                logger.info("Transitioned to monitoring")
            } else {
                await stateMachine.pause(forMinutes: AppServices.settingsStore.autoResumeMinutes)
                logger.info("Transitioned to paused for \(AppServices.settingsStore.autoResumeMinutes) minute(s)")
            }

            await refreshPopoverContent()
        }
    }

    private func makePlaceholderBaseline() -> BaselineProfile {
        BaselineProfile(
            id: UUID(),
            createdAt: Date(),
            normalizedLandmarks: [:],
            captureQuality: 1.0,
            referenceShoulderWidth: 1.0
        )
    }

    private func openSettingsWindow() {
        logger.info("Settings tapped")
        NSApp.activate(ignoringOtherApps: true)

        let showSettingsWorked = NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
        logger.info("showSettingsWindow: result=\(showSettingsWorked)")
        if showSettingsWorked {
            logger.info("Settings action succeeded; window count=\(NSApp.windows.count)")
            if !hasVisibleSettingsWindow() {
                logger.warning("No settings window visible after action; presenting manual fallback")
                presentManualSettingsWindow()
            }
            return
        }

        let showPreferencesWorked = NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
        logger.info("showPreferencesWindow: result=\(showPreferencesWorked)")
        if !showPreferencesWorked {
            presentManualSettingsWindow()
        }
    }

    private func presentCalibrationWindow() {
        if let existingWindow = calibrationWindowController?.window {
            logger.info("Reusing existing calibration window")
            existingWindow.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        logger.info("Presenting calibration window")
        let view = CalibrationWindow(viewModel: calibrationViewModel)
        let hostingController = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "Calibration"
        window.setContentSize(NSSize(width: 720, height: 520))
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false

        let controller = NSWindowController(window: window)
        calibrationWindowController = controller
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func presentManualSettingsWindow() {
        if let existing = settingsWindowController?.window {
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        logger.info("Presenting manual settings window fallback")

        let settingsViewModel = SettingsViewModel(
            store: AppServices.settingsStore,
            updaterController: AppServices.updaterController
        )

        let view = SettingsWindow(
            viewModel: settingsViewModel,
            onRecalibrate: { [weak self] in self?.presentCalibrationWindow() },
            onOpenPrivacySettings: { NSWorkspace.shared.open(CameraPermission.systemSettingsURL) },
            onCheckForUpdates: { AppServices.updaterController.checkForUpdates(nil) }
        )

        let hostingController = NSHostingController(rootView: view)
        let window = NSWindow(contentViewController: hostingController)
        window.title = "Settings"
        window.setContentSize(NSSize(width: 520, height: 440))
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        let controller = NSWindowController(window: window)
        settingsWindowController = controller
        controller.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func hasVisibleSettingsWindow() -> Bool {
        NSApp.windows.contains { window in
            guard window.isVisible else { return false }
            if window.title.localizedCaseInsensitiveContains("settings") {
                return true
            }
            return window.identifier?.rawValue == "RectoSettingsWindow"
        }
    }
}

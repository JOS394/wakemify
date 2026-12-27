import AppKit
import SwiftUI
import Combine

/// Ultra-lightweight AppKit status bar controller with lazy popover allocation.
@MainActor
public final class StatusBarController: NSObject, NSPopoverDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover?
    private var appState: AppState
    private var cancellables = Set<AnyCancellable>()

    public init(appState: AppState) {
        self.appState = appState
        super.init()

        setupStatusItem()
        observeState()
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            updateIcon()
            updateTooltip()
            button.action = #selector(handleStatusBarClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        }
    }

    private func observeState() {
        appState.powerManager.$isActive
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] isActive in
                guard let self else { return }
                self.updateIcon(isActive: isActive, mode: self.appState.powerManager.mode)
                self.updateTooltip(
                    isActive: isActive,
                    mode: self.appState.powerManager.mode,
                    remainingSeconds: isActive ? self.appState.powerManager.remainingSeconds : 0
                )
            }
            .store(in: &cancellables)

        appState.powerManager.$mode
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] mode in
                guard let self else { return }
                self.updateIcon(isActive: self.appState.powerManager.isActive, mode: mode)
                self.updateTooltip(
                    isActive: self.appState.powerManager.isActive,
                    mode: mode,
                    remainingSeconds: self.appState.powerManager.remainingSeconds
                )
            }
            .store(in: &cancellables)

        appState.powerManager.$remainingSeconds
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] remainingSeconds in
                guard let self else { return }
                self.updateTooltip(
                    isActive: self.appState.powerManager.isActive,
                    mode: self.appState.powerManager.mode,
                    remainingSeconds: remainingSeconds
                )
            }
            .store(in: &cancellables)
    }

    private func updateIcon(isActive: Bool? = nil, mode: SleepPreventionMode? = nil) {
        guard let button = statusItem.button else { return }
        let active = isActive ?? appState.powerManager.isActive
        let currentMode = mode ?? appState.powerManager.mode
        let iconName: String
        if !active {
            iconName = "moon.fill"
        } else if currentMode == .systemOnly {
            iconName = "bolt.fill"
        } else {
            iconName = "sun.max.fill"
        }
        
        if let image = NSImage(systemSymbolName: iconName, accessibilityDescription: "Wakemify") {
            let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
            button.image = image.withSymbolConfiguration(config)
            button.imagePosition = .imageLeft
            button.title = ""
        }
    }

    private func updateTooltip(
        isActive: Bool? = nil,
        mode: SleepPreventionMode? = nil,
        remainingSeconds: Int? = nil
    ) {
        guard let button = statusItem.button else { return }
        let active = isActive ?? appState.powerManager.isActive
        let currentMode = mode ?? appState.powerManager.mode
        let remaining = remainingSeconds ?? appState.powerManager.remainingSeconds
        if !active {
            button.toolTip = "Wakemify: Inactivo (clic derecho para activar)"
        } else {
            let modeLabel = currentMode == .systemOnly ? "Solo sistema" : "Pantalla + sistema"
            let formatted = AppState.formatDuration(seconds: remaining)
            button.toolTip = formatted.isEmpty
                ? "Wakemify: Activo — \(modeLabel) (Indefinido)"
                : "Wakemify: Activo — \(modeLabel) (\(formatted))"
        }
    }

    @objc private func handleStatusBarClick(_ sender: AnyObject?) {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseDown ||
            (event?.type == .leftMouseDown && event?.modifierFlags.contains(.control) == true)

        if isRightClick {
            closePopover(sender)
            appState.toggleIndefinite()
            return
        }

        togglePopover(sender)
    }

    private func togglePopover(_ sender: AnyObject?) {
        if let popover = popover, popover.isShown {
            closePopover(sender)
        } else {
            showPopover(sender)
        }
    }

    public func showPopover(_ sender: AnyObject? = nil) {
        guard let button = statusItem.button else { return }

        if let popover = popover, popover.isShown {
            NSApp.activate(ignoringOtherApps: true)
            popover.contentViewController?.view.window?.makeKey()
            return
        }

        // LAZY LOAD: Allocate SwiftUI views ONLY when clicked
        let popover = NSPopover()
        popover.behavior = .transient
        popover.delegate = self

        let contentView = ContentView().environmentObject(appState)
        let hostingController = NSHostingController(rootView: contentView)
        hostingController.sizingOptions = .preferredContentSize
        popover.contentViewController = hostingController

        self.popover = popover
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func closePopover(_ sender: AnyObject?) {
        popover?.performClose(sender)
    }

    public func popoverDidClose(_ notification: Notification) {
        // LAZY UNLOAD: Instantly release SwiftUI view hierarchy on close to minimize RAM
        popover?.contentViewController = nil
        popover = nil
    }
}

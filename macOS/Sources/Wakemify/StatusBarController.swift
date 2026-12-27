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
            button.action = #selector(togglePopover(_:))
            button.target = self
            button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        }
    }

    private func observeState() {
        appState.powerManager.$isActive
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] isActive in
                self?.updateIcon(isActive: isActive)
            }
            .store(in: &cancellables)
    }

    private func updateIcon(isActive: Bool? = nil) {
        guard let button = statusItem.button else { return }
        let active = isActive ?? appState.powerManager.isActive
        let iconName = active ? "sun.max.fill" : "moon.fill"
        
        if let image = NSImage(systemSymbolName: iconName, accessibilityDescription: "Wakemify") {
            let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
            button.image = image.withSymbolConfiguration(config)
            button.imagePosition = .imageLeft
            button.title = ""
        }
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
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

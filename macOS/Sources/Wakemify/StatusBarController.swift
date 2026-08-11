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
        appState.powerManager.objectWillChange
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.updateIcon()
                }
            }
            .store(in: &cancellables)
    }

    private func updateIcon() {
        guard let button = statusItem.button else { return }
        let isActive = appState.powerManager.isActive
        let iconName = isActive ? "sun.max.fill" : "moon.fill"
        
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

    private func showPopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }

        // LAZY LOAD: Allocate SwiftUI views ONLY when clicked
        let popover = NSPopover()
        popover.contentSize = NSSize(width: 240, height: 300)
        popover.behavior = .transient
        popover.delegate = self
        
        let contentView = ContentView().environmentObject(appState)
        let hostingController = NSHostingController(rootView: contentView)
        popover.contentViewController = hostingController
        
        self.popover = popover
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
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

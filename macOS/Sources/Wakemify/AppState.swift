import Foundation
import AppKit
import Combine

/// Central application state coordinator.
@MainActor
public final class AppState: ObservableObject {
    @Published public private(set) var powerManager: PowerManager
    @Published public private(set) var launchManager: LaunchAtLoginManager

    private var cancellables = Set<AnyCancellable>()

    public init(powerManager: PowerManager? = nil, launchManager: LaunchAtLoginManager? = nil) {
        let pm = powerManager ?? PowerManager()
        let lm = launchManager ?? LaunchAtLoginManager()
        self.powerManager = pm
        self.launchManager = lm

        // Forward objectWillChange from child managers to AppState
        pm.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        lm.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)
    }

    /// Formats a duration in seconds as `H:MM:SS` (when >= 1 hour) or `MM:SS`.
    public static func formatDuration(seconds: Int) -> String {
        guard seconds > 0 else { return "" }
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%d:%02d", m, s)
    }

    /// Formatted remaining time string.
    public var formattedRemainingTime: String {
        Self.formatDuration(seconds: powerManager.remainingSeconds)
    }

    // MARK: - Actions

    public func activateIndefinite() {
        powerManager.activate()
    }

    public func toggleIndefinite() {
        powerManager.toggleIndefinite()
    }

    public func activate(minutes: Int) {
        powerManager.activate(durationMinutes: minutes)
    }

    public func deactivate() {
        powerManager.deactivate()
    }

    public func toggleLaunchAtStartup() {
        launchManager.setEnabled(!launchManager.isEnabled)
    }

    public func openURL(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }

    public func quit() {
        powerManager.deactivate()
        NSApplication.shared.terminate(nil)
    }
}

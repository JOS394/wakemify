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

    /// Formatted timer string MM:SS
    public var formattedRemainingTime: String {
        let seconds = powerManager.remainingSeconds
        guard seconds > 0 else { return "" }
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }

    // MARK: - Actions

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

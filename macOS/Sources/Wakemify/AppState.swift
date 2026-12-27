import Foundation
import AppKit
import Combine

/// Supported `wakemify://` URL scheme commands for Terminal, Shortcuts, Raycast, and scripts.
public enum WakemifyURLCommand: Equatable {
    case activate(minutes: Int?, mode: SleepPreventionMode?)
    case deactivate
    case toggle

    public static let maxDurationMinutes = 1440 // 24 hours

    public static func parse(_ url: URL) -> WakemifyURLCommand? {
        guard url.scheme?.lowercased() == "wakemify",
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              let action = components.host?.lowercased() else {
            return nil
        }

        let queryItems = components.queryItems ?? []
        let queryValue: (String) -> String? = { name in
            queryItems.first { $0.name.lowercased() == name }?.value
        }

        switch action {
        case "activate":
            var parsedMinutes: Int? = nil
            if let rawMinutes = queryValue("minutes") {
                guard let value = Int(rawMinutes), (1...maxDurationMinutes).contains(value) else {
                    return nil
                }
                parsedMinutes = value
            }

            var parsedMode: SleepPreventionMode? = nil
            if let rawMode = queryValue("mode")?.lowercased() {
                guard let value = SleepPreventionMode(rawValue: rawMode) else {
                    return nil
                }
                parsedMode = value
            }

            return .activate(minutes: parsedMinutes, mode: parsedMode)
        case "deactivate":
            return .deactivate
        case "toggle":
            return .toggle
        default:
            return nil
        }
    }
}

/// Central application state coordinator.
@MainActor
public final class AppState: ObservableObject {
    @Published public private(set) var powerManager: PowerManager
    @Published public private(set) var launchManager: LaunchAtLoginManager
    @Published public private(set) var batteryMonitor: BatteryMonitor

    private var cancellables = Set<AnyCancellable>()

    public init(
        powerManager: PowerManager? = nil,
        launchManager: LaunchAtLoginManager? = nil,
        batteryMonitor: BatteryMonitor? = nil
    ) {
        let pm = powerManager ?? PowerManager()
        let lm = launchManager ?? LaunchAtLoginManager()
        let bm = batteryMonitor ?? BatteryMonitor()
        self.powerManager = pm
        self.launchManager = lm
        self.batteryMonitor = bm

        bm.onProtectionTriggered = { [weak self] in
            self?.powerManager.deactivate()
        }

        // Forward objectWillChange from child managers to AppState
        pm.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        lm.objectWillChange
            .sink { [weak self] _ in self?.objectWillChange.send() }
            .store(in: &cancellables)

        bm.objectWillChange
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

    public func toggleSystemOnlyMode() {
        let next: SleepPreventionMode = powerManager.mode == .systemOnly ? .displayAndSystem : .systemOnly
        powerManager.setMode(next)
    }

    public func toggleLowBatteryProtection() {
        batteryMonitor.deactivateOnLowBattery.toggle()
    }

    public func toggleUnplugProtection() {
        batteryMonitor.deactivateOnUnplug.toggle()
    }

    @discardableResult
    public func handleURL(_ url: URL) -> Bool {
        guard let command = WakemifyURLCommand.parse(url) else { return false }
        switch command {
        case .activate(let minutes, let mode):
            if let mode {
                powerManager.setMode(mode)
            }
            if let minutes {
                powerManager.activate(durationMinutes: minutes)
            } else {
                powerManager.activate()
            }
        case .deactivate:
            powerManager.deactivate()
        case .toggle:
            powerManager.toggleIndefinite()
        }
        return true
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

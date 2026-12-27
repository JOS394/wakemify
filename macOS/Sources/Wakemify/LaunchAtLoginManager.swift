import Foundation
import ServiceManagement
import Combine

/// Manages macOS launch-at-login settings using SMAppService (macOS 13+).
@MainActor
public final class LaunchAtLoginManager: ObservableObject {
    @Published public private(set) var isEnabled: Bool = false

    public init() {
        refreshStatus()
    }

    /// Refreshes current status from SMAppService.
    public func refreshStatus() {
        if #available(macOS 13.0, *) {
            isEnabled = SMAppService.mainApp.status == .enabled
        } else {
            isEnabled = false
        }
    }

    private static let legacyLaunchAgentURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/LaunchAgents/com.wakemify.launcher.plist")

    /// Toggles launch at login state.
    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
        removeLegacyLaunchAgentIfPresent()

        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    if SMAppService.mainApp.status != .enabled {
                        try SMAppService.mainApp.register()
                    }
                } else {
                    if SMAppService.mainApp.status == .enabled {
                        try SMAppService.mainApp.unregister()
                    }
                }
                refreshStatus()
                return isEnabled
            } catch {
                print("[Wakemify] Error setting launch at login: \(error.localizedDescription)")
                refreshStatus()
                return false
            }
        }
        return false
    }

    /// Removes the legacy v1 LaunchAgent plist so SMAppService is the single source of truth.
    private func removeLegacyLaunchAgentIfPresent() {
        let url = Self.legacyLaunchAgentURL
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        try? FileManager.default.removeItem(at: url)
    }
}

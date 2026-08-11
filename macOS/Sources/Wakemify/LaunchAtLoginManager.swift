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

    /// Toggles launch at login state.
    @discardableResult
    public func setEnabled(_ enabled: Bool) -> Bool {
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
}

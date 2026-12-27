import AppKit

/// Application delegate initializing the status bar controller without SwiftUI window scenes.
@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusBarController: StatusBarController?
    private let appState = AppState()

    static func main() {
        if CommandLine.arguments.contains("--self-test") {
            runSelfTests()
            return
        }

        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) {
            app.run()
        }
    }

    private static func runSelfTests() {
        // Duration formatting
        precondition(AppState.formatDuration(seconds: 0) == "")
        precondition(AppState.formatDuration(seconds: 65) == "1:05")
        precondition(AppState.formatDuration(seconds: 1800) == "30:00")
        precondition(AppState.formatDuration(seconds: 3600) == "1:00:00")
        precondition(AppState.formatDuration(seconds: 18000) == "5:00:00")

        // URL scheme parsing & trust-boundary validation
        precondition(WakemifyURLCommand.parse(URL(string: "wakemify://activate")!) == .activate(minutes: nil, mode: nil))
        precondition(WakemifyURLCommand.parse(URL(string: "wakemify://activate?minutes=60&mode=system")!) == .activate(minutes: 60, mode: .systemOnly))
        precondition(WakemifyURLCommand.parse(URL(string: "wakemify://activate?minutes=0")!) == nil)
        precondition(WakemifyURLCommand.parse(URL(string: "wakemify://activate?minutes=9999")!) == nil)
        precondition(WakemifyURLCommand.parse(URL(string: "wakemify://activate?mode=invalid")!) == nil)
        precondition(WakemifyURLCommand.parse(URL(string: "wakemify://deactivate")!) == .deactivate)
        precondition(WakemifyURLCommand.parse(URL(string: "wakemify://toggle")!) == .toggle)
        precondition(WakemifyURLCommand.parse(URL(string: "https://example.com")!) == nil)

        // Battery protection logic
        let ac = BatteryStatus(hasBattery: true, isOnBattery: false, levelPercent: 15)
        let batOk = BatteryStatus(hasBattery: true, isOnBattery: true, levelPercent: 50)
        let batLow = BatteryStatus(hasBattery: true, isOnBattery: true, levelPercent: 20)
        precondition(!BatteryMonitor.shouldDeactivate(previous: .desktop, current: .desktop, deactivateOnLowBattery: true, lowBatteryThreshold: 20, deactivateOnUnplug: true))
        precondition(!BatteryMonitor.shouldDeactivate(previous: ac, current: ac, deactivateOnLowBattery: true, lowBatteryThreshold: 20, deactivateOnUnplug: true))
        precondition(!BatteryMonitor.shouldDeactivate(previous: batOk, current: batOk, deactivateOnLowBattery: true, lowBatteryThreshold: 20, deactivateOnUnplug: true))
        precondition(BatteryMonitor.shouldDeactivate(previous: ac, current: batOk, deactivateOnLowBattery: false, lowBatteryThreshold: 20, deactivateOnUnplug: true))
        precondition(BatteryMonitor.shouldDeactivate(previous: batOk, current: batLow, deactivateOnLowBattery: true, lowBatteryThreshold: 20, deactivateOnUnplug: false))

        print("PASS: Self-tests succeeded.")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if let bundleID = Bundle.main.bundleIdentifier {
            let existing = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
                .filter { $0 != NSRunningApplication.current }
            if let running = existing.first {
                running.activate()
                NSApp.terminate(nil)
                return
            }
        }

        statusBarController = StatusBarController(appState: appState)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        statusBarController?.showPopover()
        return false
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            appState.handleURL(url)
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        appState.deactivate()
    }
}

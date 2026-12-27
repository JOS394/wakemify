import Foundation
import IOKit.pwr_mgt
import Combine

/// Controls whether the display stays awake or only system idle sleep is prevented.
public enum SleepPreventionMode: String, CaseIterable {
    case displayAndSystem = "display"
    case systemOnly = "system"

    public var assertionType: CFString {
        switch self {
        case .displayAndSystem:
            return kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString
        case .systemOnly:
            return kIOPMAssertionTypePreventUserIdleSystemSleep as CFString
        }
    }
}

/// Manages macOS system power assertions to prevent display or system sleep.
@MainActor
public final class PowerManager: ObservableObject {
    private static let modeKey = "wakemify.sleepPreventionMode"

    @Published public private(set) var isActive: Bool = false
    @Published public private(set) var remainingSeconds: Int = 0
    /// `nil` when inactive, `0` when active indefinitely, or timer duration in minutes.
    @Published public private(set) var activeDurationMinutes: Int? = nil
    @Published public private(set) var mode: SleepPreventionMode

    private var assertionID: IOPMAssertionID = 0
    private var timer: Timer?
    private var expirationDate: Date?
    private var activeReason: String = "Wakemify - Keeping Mac awake"

    public init() {
        let saved = UserDefaults.standard.string(forKey: Self.modeKey)
        self.mode = saved.flatMap(SleepPreventionMode.init(rawValue:)) ?? .displayAndSystem
    }

    deinit {
        // Guarantee assertion release if manager is deallocated
        if assertionID != 0 {
            IOPMAssertionRelease(assertionID)
        }
    }

    /// Updates sleep prevention mode, seamlessly swapping the active assertion without resetting timers.
    public func setMode(_ newMode: SleepPreventionMode) {
        guard mode != newMode else { return }
        mode = newMode
        UserDefaults.standard.set(newMode.rawValue, forKey: Self.modeKey)

        guard isActive else { return }
        releaseAssertion()
        if !createAssertion(reason: activeReason) {
            deactivate()
        }
    }

    /// Activates sleep prevention indefinitely.
    @discardableResult
    public func activate(reason: String = "Wakemify - Keeping Mac awake") -> Bool {
        stopTimer()

        if isActive {
            releaseAssertion()
        }

        activeReason = reason
        if createAssertion(reason: reason) {
            isActive = true
            activeDurationMinutes = 0
            remainingSeconds = 0
            expirationDate = nil
            return true
        } else {
            isActive = false
            activeDurationMinutes = nil
            assertionID = 0
            return false
        }
    }

    /// Activates sleep prevention for a specified duration in minutes.
    @discardableResult
    public func activate(durationMinutes: Int, reason: String = "Wakemify - Keeping Mac awake") -> Bool {
        guard durationMinutes > 0 else {
            deactivate()
            return false
        }

        guard activate(reason: reason) else {
            return false
        }

        let totalSeconds = durationMinutes * 60
        activeDurationMinutes = durationMinutes
        remainingSeconds = totalSeconds
        expirationDate = Date().addingTimeInterval(TimeInterval(totalSeconds))

        startTimer()
        return true
    }

    /// Deactivates sleep prevention.
    public func deactivate() {
        stopTimer()
        releaseAssertion()
        isActive = false
        activeDurationMinutes = nil
        remainingSeconds = 0
        expirationDate = nil
    }

    /// Toggles indefinite activation state.
    @discardableResult
    public func toggleIndefinite() -> Bool {
        if isActive {
            deactivate()
            return false
        } else {
            return activate()
        }
    }

    // MARK: - Private Helpers

    @discardableResult
    private func createAssertion(reason: String) -> Bool {
        let cfReason = reason as CFString
        let result = IOPMAssertionCreateWithName(
            mode.assertionType,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            cfReason,
            &assertionID
        )
        if result != kIOReturnSuccess {
            assertionID = 0
            return false
        }
        return true
    }

    private func releaseAssertion() {
        if assertionID != 0 {
            IOPMAssertionRelease(assertionID)
            assertionID = 0
        }
    }

    private func startTimer() {
        stopTimer()
        let t = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickTimer()
            }
        }
        t.tolerance = 0.2 // Allow macOS kernel timer coalescing for zero CPU/RAM impact
        timer = t
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func tickTimer() {
        guard let expirationDate = expirationDate else {
            stopTimer()
            remainingSeconds = 0
            return
        }

        let remaining = Int(ceil(expirationDate.timeIntervalSinceNow))
        if remaining <= 0 {
            deactivate()
        } else {
            remainingSeconds = remaining
        }
    }
}

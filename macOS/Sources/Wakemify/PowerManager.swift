import Foundation
import IOKit.pwr_mgt
import Combine

/// Manages macOS system power assertions to prevent display sleep.
@MainActor
public final class PowerManager: ObservableObject {
    @Published public private(set) var isActive: Bool = false
    @Published public private(set) var remainingSeconds: Int = 0
    /// `nil` when inactive, `0` when active indefinitely, or timer duration in minutes.
    @Published public private(set) var activeDurationMinutes: Int? = nil

    private var assertionID: IOPMAssertionID = 0
    private var timer: Timer?
    private var expirationDate: Date?

    public init() {}

    deinit {
        // Guarantee assertion release if manager is deallocated
        if assertionID != 0 {
            IOPMAssertionRelease(assertionID)
        }
    }

    /// Activates display sleep prevention indefinitely.
    @discardableResult
    public func activate(reason: String = "Wakemify - Keeping display awake") -> Bool {
        stopTimer()

        if isActive {
            releaseAssertion()
        }

        let cfReason = reason as CFString
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            cfReason,
            &assertionID
        )

        if result == kIOReturnSuccess {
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

    /// Activates display sleep prevention for a specified duration in minutes.
    @discardableResult
    public func activate(durationMinutes: Int, reason: String = "Wakemify - Keeping display awake") -> Bool {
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

    /// Deactivates display sleep prevention.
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

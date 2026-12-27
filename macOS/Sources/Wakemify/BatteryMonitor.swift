import Foundation
import IOKit.ps
import Combine

/// Snapshot of the Mac's internal battery state.
public struct BatteryStatus: Equatable {
    public let hasBattery: Bool
    public let isOnBattery: Bool
    public let levelPercent: Int?

    public static let desktop = BatteryStatus(hasBattery: false, isOnBattery: false, levelPercent: nil)
}

/// Zero-polling IOKit power source monitor for automatic battery protection.
@MainActor
public final class BatteryMonitor: ObservableObject {
    nonisolated public static let defaultLowBatteryThreshold = 20

    private static let lowBatteryKey = "wakemify.deactivateOnLowBattery"
    private static let unplugKey = "wakemify.deactivateOnUnplug"

    @Published public private(set) var status: BatteryStatus = .desktop
    @Published public var deactivateOnLowBattery: Bool {
        didSet { UserDefaults.standard.set(deactivateOnLowBattery, forKey: Self.lowBatteryKey) }
    }
    @Published public var deactivateOnUnplug: Bool {
        didSet { UserDefaults.standard.set(deactivateOnUnplug, forKey: Self.unplugKey) }
    }

    public let lowBatteryThreshold: Int
    public var onProtectionTriggered: (() -> Void)?

    private var runLoopSource: CFRunLoopSource?

    public init(lowBatteryThreshold: Int = BatteryMonitor.defaultLowBatteryThreshold) {
        self.lowBatteryThreshold = lowBatteryThreshold
        let defaults = UserDefaults.standard
        if defaults.object(forKey: Self.lowBatteryKey) == nil {
            self.deactivateOnLowBattery = true
        } else {
            self.deactivateOnLowBattery = defaults.bool(forKey: Self.lowBatteryKey)
        }
        self.deactivateOnUnplug = defaults.bool(forKey: Self.unplugKey)

        self.status = Self.readSystemBatteryStatus()
        startObserving()
    }

    deinit {
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            CFRunLoopSourceInvalidate(source)
        }
    }

    /// Pure decision logic for battery protection triggers.
    public static func shouldDeactivate(
        previous: BatteryStatus,
        current: BatteryStatus,
        deactivateOnLowBattery: Bool,
        lowBatteryThreshold: Int,
        deactivateOnUnplug: Bool
    ) -> Bool {
        guard current.hasBattery, current.isOnBattery else { return false }

        if deactivateOnUnplug && !previous.isOnBattery {
            return true
        }

        if deactivateOnLowBattery, let level = current.levelPercent, level <= lowBatteryThreshold {
            return true
        }

        return false
    }

    public func refreshStatus() {
        let previous = status
        let current = Self.readSystemBatteryStatus()
        status = current

        if Self.shouldDeactivate(
            previous: previous,
            current: current,
            deactivateOnLowBattery: deactivateOnLowBattery,
            lowBatteryThreshold: lowBatteryThreshold,
            deactivateOnUnplug: deactivateOnUnplug
        ) {
            onProtectionTriggered?()
        }
    }

    private func startObserving() {
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard let source = IOPSNotificationCreateRunLoopSource({ ctx in
            guard let ctx else { return }
            let monitor = Unmanaged<BatteryMonitor>.fromOpaque(ctx).takeUnretainedValue()
            Task { @MainActor in
                monitor.refreshStatus()
            }
        }, context)?.takeRetainedValue() else {
            return
        }

        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    public static func readSystemBatteryStatus() -> BatteryStatus {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            return .desktop
        }

        for item in list {
            guard let desc = IOPSGetPowerSourceDescription(info, item)?.takeUnretainedValue() as? [String: Any],
                  (desc[kIOPSTypeKey] as? String) == kIOPSInternalBatteryType else {
                continue
            }

            let state = desc[kIOPSPowerSourceStateKey] as? String
            let isOnBattery = (state == kIOPSBatteryPowerValue)

            var levelPercent: Int? = nil
            if let current = desc[kIOPSCurrentCapacityKey] as? Int,
               let max = desc[kIOPSMaxCapacityKey] as? Int,
               max > 0 {
                levelPercent = Int((Double(current) / Double(max)) * 100.0)
            }

            return BatteryStatus(hasBattery: true, isOnBattery: isOnBattery, levelPercent: levelPercent)
        }

        return .desktop
    }
}

#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
BIN="${1:-$SCRIPT_DIR/.build/release/Wakemify}"

if [ ! -x "$BIN" ]; then
    echo "Building Wakemify..."
    (cd "$SCRIPT_DIR" && swift build -c release)
    BIN="$SCRIPT_DIR/.build/release/Wakemify"
fi

swift - "$BIN" <<'SWIFT'
import AppKit
import CoreGraphics
import Foundation

let binaryPath = CommandLine.arguments[1]
let proc = Process()
proc.executableURL = URL(fileURLWithPath: binaryPath)
try proc.run()
let pid = proc.processIdentifier
defer {
    if proc.isRunning {
        proc.terminate()
        proc.waitUntilExit()
    }
}

Thread.sleep(forTimeInterval: 1.5)

precondition(proc.isRunning, "Wakemify exited unexpectedly")
let runningApp = NSRunningApplication(processIdentifier: pid)
precondition(runningApp?.isFinishedLaunching == true, "Wakemify did not finish launching")
precondition(runningApp?.activationPolicy == .accessory, "Expected .accessory policy")

let list = CGWindowListCopyWindowInfo([.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
let normalWindows = list.filter {
    ($0[kCGWindowOwnerPID as String] as? Int32) == pid &&
    ($0[kCGWindowLayer as String] as? Int) == 0
}
precondition(normalWindows.isEmpty, "Expected 0 normal/Settings windows, found \(normalWindows.count)")

print("PASS: Wakemify launched as accessory app with 0 normal/Settings windows.")
SWIFT

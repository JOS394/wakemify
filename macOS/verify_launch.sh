#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
UNIVERSAL_BIN="$SCRIPT_DIR/build/Wakemify.app/Contents/MacOS/Wakemify"
ARM64_BIN="$SCRIPT_DIR/.build/arm64-apple-macosx/release/Wakemify"
BIN="${1:-$ARM64_BIN}"

if [ ! -x "$BIN" ]; then
    echo "Building universal Wakemify..."
    "$SCRIPT_DIR/build_app.sh"
    BIN="$ARM64_BIN"
fi

# 1. Unit self-tests (duration formatting, URL parsing, battery protection)
"$BIN" --self-test

# 2. Verify universal architectures in packaged app bundle
if [ -x "$UNIVERSAL_BIN" ]; then
    ARCHS="$(lipo -archs "$UNIVERSAL_BIN")"
    echo "Bundle architectures: $ARCHS"
    echo "$ARCHS" | grep -q "arm64" && echo "$ARCHS" | grep -q "x86_64"
fi

# 3. Verify live launch produces accessory policy and 0 normal/Settings windows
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

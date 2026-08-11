import SwiftUI
import AppKit

/// Reusable static color tokens to prevent heap allocations during view body renders.
public enum Theme {
    public static let goldAccent = Color(red: 0.83, green: 0.64, blue: 0.45) // #d4a373
    public static let controlBackground = Color(NSColor.controlBackgroundColor)
    public static let selectedBackground = Color(NSColor.selectedContentBackgroundColor)
    public static let separator = Color(NSColor.separatorColor)
    public static let windowBackground = Color(NSColor.windowBackgroundColor)
}

// Putting the game on the display you picked, at that display's fastest refresh rate.
import AppKit

/// CoreGraphics' ID for a screen.
func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
    (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
}

/// Every connected, active display.
private func activeDisplays() -> [CGDirectDisplayID] {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetActiveDisplayList(count, &ids, &count)
    return Array(ids.prefix(Int(count)))
}

/// The display's current resolution at the highest refresh rate it offers (macOS often picks 60 Hz on a 180 Hz monitor).
private func fastestMode(of id: CGDirectDisplayID) -> CGDisplayMode? {
    guard let current = CGDisplayCopyDisplayMode(id) else { return nil }
    let options = [kCGDisplayShowDuplicateLowResolutionModes: kCFBooleanTrue] as CFDictionary
    let modes = (CGDisplayCopyAllDisplayModes(id, options) as? [CGDisplayMode]) ?? []
    let sameSize = modes.filter { mode in
        mode.width == current.width && mode.height == current.height
            && mode.pixelWidth == current.pixelWidth && mode.pixelHeight == current.pixelHeight
    }
    return sameSize.max { $0.refreshRate < $1.refreshRate }
}

/// Wine opens fullscreen games on macOS's main display and has no setting to change that. So while CS2 runs, the game
/// display becomes the main one (the menu bar moves there) at its fastest refresh rate. The change lasts only while
/// Vaelos is open, and restoreDisplays() undoes it as soon as CS2 closes. Returns the refresh rate in Hz (0 if unknown).
func prepareGameDisplay(_ screen: NSScreen) -> Int {
    guard let id = displayID(of: screen) else { return 0 }
    var config: CGDisplayConfigRef?
    guard CGBeginDisplayConfiguration(&config) == .success else { return 0 }

    // The main display is the one at (0, 0): shift every display by the game display's origin, keeping the arrangement.
    let shift = CGDisplayBounds(id).origin
    for display in activeDisplays() {
        let origin = CGDisplayBounds(display).origin
        CGConfigureDisplayOrigin(config, display, Int32(origin.x - shift.x), Int32(origin.y - shift.y))
    }
    let mode = fastestMode(of: id)
    if let mode {
        CGConfigureDisplayWithDisplayMode(config, id, mode, nil)
    }
    guard CGCompleteDisplayConfiguration(config, .forAppOnly) == .success else {
        CGCancelDisplayConfiguration(config)
        return 0
    }
    return Int((mode ?? CGDisplayCopyDisplayMode(id))?.refreshRate.rounded() ?? 0)
}

/// Back to the arrangement and refresh rates set in System Settings.
func restoreDisplays() {
    CGRestorePermanentDisplayConfiguration()
}

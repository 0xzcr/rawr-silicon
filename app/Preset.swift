// The two graphics presets, and the display the game opens on.
import AppKit

/// UserDefaults key holding the name of the display picked for the game.
let gameDisplayKey = "gameDisplay"

/// The display the game opens on: the one picked in the app (remembered by name), else macOS's main display.
/// Vaelos makes it the main display while CS2 runs, because that is where Wine puts fullscreen games.
func gameScreen() -> NSScreen? {
    let picked = UserDefaults.standard.string(forKey: gameDisplayKey)
    return NSScreen.screens.first { $0.localizedName == picked } ?? NSScreen.screens.first
}

/// Measured on an M2 Max, Dust2 with 10 bots: Smooth ~130 fps, Sharp ~90 fps (see docs/RESULTS.md).
enum Preset: String, CaseIterable, Identifiable {
    case smooth = "Smooth"
    case sharp = "Sharp"

    var id: String { rawValue }

    var caption: String {
        switch self {
        case .smooth: return "Half resolution, highest fps. Best for competitive play."
        case .sharp: return "Full Retina resolution, lower fps."
        }
    }

    /// Fullscreen size on `screen`: real pixels for Sharp (needs Wine's Retina mode), macOS's scaled size for Smooth.
    /// Both are the display's current mode, so the screen never switches modes.
    func resolution(on screen: NSScreen) -> (width: Int, height: Int) {
        let scale = usesRetina(on: screen) ? screen.backingScaleFactor : 1
        let width = Int(screen.frame.width * scale)
        let height = Int(screen.frame.height * scale)
        return (width, height)
    }

    /// Wine's Retina mode only for Sharp on a Retina screen: on a 1x monitor it would make Wine report twice the
    /// real size (3840x2160 for a 1080p screen) and the game would fill a quarter of it.
    func usesRetina(on screen: NSScreen) -> Bool {
        self == .sharp && screen.backingScaleFactor > 1
    }
}

# AirTune

A lightweight native macOS SwiftUI utility for tuning speed, visual overhead, and resource usage on MacBook Air (M2) running macOS 27.0 (Golden Gate).

## Download & Install

1. Download **`AirTune-1.0.0.dmg`** from the [Latest Release](https://github.com/maikunari/AirTune/releases/latest).
2. Double-click the `.dmg` file to open it.
3. Drag **AirTune.app** onto the **Applications** folder shortcut.
4. Launch **AirTune** from Applications or Spotlight (`⌘Space`).

> **Note on first launch (unsigned / ad-hoc signed build):** Because AirTune is distributed directly without a paid Apple Developer notarization certificate, macOS Gatekeeper may warn on first launch. To open it:
> - Go to **System Settings → Privacy & Security** and click **Open Anyway**, *or*
> - Run `xattr -cr /Applications/AirTune.app` in Terminal and open it normally.

## Features
- **Live Telemetry**: Displays memory usage, fanless thermal state, battery/power status, and live Accessibility / Low Power Mode indicators.
- **Direct Tweaks**: One-click toggles for Dock auto-hide speed, Scale minimize, Mission Control duration, window/Finder/Quick Look animations, wallpaper tinting, Stage Manager, click-wallpaper-to-reveal-desktop, window restoration, and more.
- **Golden Gate 27.0 System Settings Shortcuts**: Monitors live state and jumps straight to Reduce Transparency (Liquid Glass), Liquid Glass Opacity Slider, Reduce Motion, Low Power Mode, Login Items, and Spotlight Indexing.
- **One-Click Presets**: Apply the **Snappy & Lean** preset or **Restore Apple Defaults** at any time.
- **Command Activity Log**: Inspect every exact `defaults` and `killall` command executed.

## Building from Source

```bash
# Build AirTune.app
./build_app.sh

# Build AirTune-1.0.0.dmg installer
./build_dmg.sh
```

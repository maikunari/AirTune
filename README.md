# AirTune

A lightweight native macOS SwiftUI utility for tuning speed, visual overhead, and resource usage on MacBook Air (M2) running macOS 27.0 (Golden Gate).

## Features
- **Live Telemetry**: Displays memory usage, fanless thermal state, battery/power status, and live Accessibility / Low Power Mode indicators.
- **Direct Tweaks**: One-click toggles for Dock auto-hide speed, Scale minimize, Mission Control duration, window/Finder/Quick Look animations, wallpaper tinting, Stage Manager, click-wallpaper-to-reveal-desktop, window restoration, and more.
- **Golden Gate 27.0 System Settings Shortcuts**: Monitors live state and jumps straight to Reduce Transparency (Liquid Glass), Liquid Glass Opacity Slider, Reduce Motion, Low Power Mode, Login Items, and Spotlight Indexing.
- **One-Click Presets**: Apply the **Snappy & Lean** preset or **Restore Apple Defaults** at any time.
- **Command Activity Log**: Inspect every exact `defaults` and `killall` command executed.

## Rebuilding

```bash
./build_app.sh
```

This builds and ad-hoc signs `AirTune.app` in this directory.

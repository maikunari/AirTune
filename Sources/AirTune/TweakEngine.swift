import Foundation
import AppKit

enum TweakCategory: String, CaseIterable, Identifiable, Sendable {
    case overview = "Overview"
    case animations = "Speed & Animations"
    case visuals = "Visuals & Glass"
    case background = "Background & Power"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .overview: return "gauge.with.dots.needle.67percent"
        case .animations: return "bolt.fill"
        case .visuals: return "sparkles.rectangle.stack"
        case .background: return "battery.100percent.bolt"
        }
    }
}

enum ImpactLevel: String, Sendable {
    case high = "High Impact"
    case medium = "Medium"
    case snappy = "Snappiness"
}

enum AffectedService: String, Hashable, Sendable {
    case dock = "Dock"
    case finder = "Finder"
    case systemUIServer = "SystemUIServer"
    case windowManager = "WindowManager"
}

enum DefaultsValue: Sendable, Equatable {
    case bool(Bool)
    case int(Int)
    case float(Double)
    case string(String)

    var defaultsTypeFlag: String {
        switch self {
        case .bool: return "-bool"
        case .int: return "-int"
        case .float: return "-float"
        case .string: return "-string"
        }
    }

    var cliValue: String {
        switch self {
        case .bool(let b): return b ? "true" : "false"
        case .int(let i): return String(i)
        case .float(let f): return String(f)
        case .string(let s): return s
        }
    }

    func matches(rawOutput: String) -> Bool {
        let trimmed = rawOutput.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch self {
        case .bool(let b):
            if b {
                return trimmed == "1" || trimmed == "true" || trimmed == "yes"
            } else {
                return trimmed == "0" || trimmed == "false" || trimmed == "no"
            }
        case .int(let i):
            return Int(trimmed) == i
        case .float(let f):
            if let parsed = Double(trimmed) {
                return abs(parsed - f) < 0.01
            }
            return false
        case .string(let s):
            return trimmed == s.lowercased()
        }
    }
}

struct DefaultsOperation: Sendable {
    let domain: String
    let key: String
    let optimizedValue: DefaultsValue
    let defaultValue: DefaultsValue? // nil means `defaults delete` restores system default
}

struct DirectTweak: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let category: TweakCategory
    let impact: ImpactLevel
    let inRecommendedPreset: Bool
    let operations: [DefaultsOperation]
    let affectedServices: [AffectedService]
}

struct SettingsShortcut: Identifiable, Sendable {
    let id: String
    let title: String
    let subtitle: String
    let category: TweakCategory
    let impact: ImpactLevel
    let urlString: String
    let buttonLabel: String
    let liveStatusKeyPath: LiveStatusKind?
}

enum LiveStatusKind: Sendable {
    case reduceTransparency
    case reduceMotion
    case increaseContrast
    case lowPowerMode
}

struct CommandLogEntry: Identifiable, Sendable {
    let id = UUID()
    let timestamp: Date
    let command: String
    let succeeded: Bool
    let note: String
}

enum TweakCatalog {
    static let directTweaks: [DirectTweak] = [
        // Speed & Animations
        DirectTweak(
            id: "instant-dock",
            title: "Instant Dock Auto-Hide",
            subtitle: "Removes the pause before the Dock appears and speeds up its slide animation.",
            category: .animations,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.dock", key: "autohide-delay", optimizedValue: .float(0.0), defaultValue: nil),
                DefaultsOperation(domain: "com.apple.dock", key: "autohide-time-modifier", optimizedValue: .float(0.15), defaultValue: nil)
            ],
            affectedServices: [.dock]
        ),
        DirectTweak(
            id: "scale-minimize",
            title: "Use Fast Scale Minimize Effect",
            subtitle: "Replaces the GPU-heavy Genie warp animation with a lightweight Scale minimize.",
            category: .animations,
            impact: .medium,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.dock", key: "mineffect", optimizedValue: .string("scale"), defaultValue: .string("genie"))
            ],
            affectedServices: [.dock]
        ),
        DirectTweak(
            id: "no-launch-bounce",
            title: "Disable Dock App Launch Bounce",
            subtitle: "Stops icons from bouncing in the Dock while opening apps.",
            category: .animations,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.dock", key: "launchanim", optimizedValue: .bool(false), defaultValue: .bool(true))
            ],
            affectedServices: [.dock]
        ),
        DirectTweak(
            id: "fast-mission-control",
            title: "Snappy Mission Control",
            subtitle: "Cuts the Mission Control & Exposé zoom duration down to 0.1 seconds.",
            category: .animations,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.dock", key: "expose-animation-duration", optimizedValue: .float(0.1), defaultValue: nil)
            ],
            affectedServices: [.dock]
        ),
        DirectTweak(
            id: "no-window-animations",
            title: "Disable Window Open/Close Animations",
            subtitle: "Makes new windows and sheets appear immediately without zoom transitions.",
            category: .animations,
            impact: .high,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "NSGlobalDomain", key: "NSAutomaticWindowAnimationsEnabled", optimizedValue: .bool(false), defaultValue: nil)
            ],
            affectedServices: []
        ),
        DirectTweak(
            id: "fast-window-resize",
            title: "Near-Instant Window & Sheet Resize",
            subtitle: "Removes the smooth resize delay on preferences panes and Cocoa dialogs.",
            category: .animations,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "NSGlobalDomain", key: "NSWindowResizeTime", optimizedValue: .float(0.001), defaultValue: nil)
            ],
            affectedServices: []
        ),
        DirectTweak(
            id: "instant-quicklook",
            title: "Instant Quick Look Popups",
            subtitle: "Eliminates the zoom-in animation when pressing Space on files in Finder.",
            category: .animations,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "NSGlobalDomain", key: "QLPanelAnimationDuration", optimizedValue: .float(0.0), defaultValue: nil)
            ],
            affectedServices: [.finder]
        ),
        DirectTweak(
            id: "no-finder-animations",
            title: "Disable Finder Window Animations",
            subtitle: "Skips Get Info, folder open, and zoom animations inside Finder.",
            category: .animations,
            impact: .medium,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.finder", key: "DisableAllAnimations", optimizedValue: .bool(true), defaultValue: nil)
            ],
            affectedServices: [.finder]
        ),

        // Visuals & Glass
        DirectTweak(
            id: "disable-wallpaper-tinting",
            title: "Disable Wallpaper Tinting in Windows",
            subtitle: "Stops windows from dynamically sampling and tinting with your desktop wallpaper.",
            category: .visuals,
            impact: .medium,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "NSGlobalDomain", key: "AppleReduceDesktopTinting", optimizedValue: .bool(true), defaultValue: nil)
            ],
            affectedServices: []
        ),
        DirectTweak(
            id: "disable-stage-manager",
            title: "Keep Stage Manager Off",
            subtitle: "Avoids continuous live thumbnail compositing of background app sets.",
            category: .visuals,
            impact: .high,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.WindowManager", key: "GloballyEnabled", optimizedValue: .bool(false), defaultValue: .bool(false))
            ],
            affectedServices: []
        ),
        DirectTweak(
            id: "disable-click-desktop",
            title: "Disable Click-Wallpaper to Reveal Desktop",
            subtitle: "Prevents accidental full-screen window scattering animations when clicking the desktop.",
            category: .visuals,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.WindowManager", key: "EnableStandardClickToShowDesktop", optimizedValue: .bool(false), defaultValue: nil)
            ],
            affectedServices: []
        ),
        DirectTweak(
            id: "no-screenshot-shadow",
            title: "Disable Screenshot Drop Shadows",
            subtitle: "Removes alpha shadow compositing from window screenshots for smaller, faster captures.",
            category: .visuals,
            impact: .snappy,
            inRecommendedPreset: false,
            operations: [
                DefaultsOperation(domain: "com.apple.screencapture", key: "disable-shadow", optimizedValue: .bool(true), defaultValue: nil)
            ],
            affectedServices: [.systemUIServer]
        ),

        // Background & Power
        DirectTweak(
            id: "no-mru-spaces",
            title: "Stop Auto-Rearranging Spaces",
            subtitle: "Keeps Mission Control Spaces in a fixed order and avoids extra Space transitions.",
            category: .background,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "com.apple.dock", key: "mru-spaces", optimizedValue: .bool(false), defaultValue: .bool(true))
            ],
            affectedServices: [.dock]
        ),
        DirectTweak(
            id: "no-window-restore",
            title: "Don't Reopen Old Windows on App Launch",
            subtitle: "Prevents apps from restoring stacks of old windows and eating RAM when reopened.",
            category: .background,
            impact: .medium,
            inRecommendedPreset: false,
            operations: [
                DefaultsOperation(domain: "NSGlobalDomain", key: "NSQuitAlwaysKeepsWindows", optimizedValue: .bool(false), defaultValue: nil)
            ],
            affectedServices: []
        ),
        DirectTweak(
            id: "fast-spring-loading",
            title: "Zero Spring-Loading Delay",
            subtitle: "Opens folders immediately when dragging files onto them in Finder.",
            category: .background,
            impact: .snappy,
            inRecommendedPreset: true,
            operations: [
                DefaultsOperation(domain: "NSGlobalDomain", key: "com.apple.springing.delay", optimizedValue: .float(0.0), defaultValue: nil)
            ],
            affectedServices: [.finder]
        ),
        DirectTweak(
            id: "hide-siri-menubar",
            title: "Hide Siri from Menu Bar",
            subtitle: "Declutters the menu bar if you don't use Siri.",
            category: .background,
            impact: .snappy,
            inRecommendedPreset: false,
            operations: [
                DefaultsOperation(domain: "com.apple.Siri", key: "StatusMenuVisible", optimizedValue: .bool(false), defaultValue: .bool(true))
            ],
            affectedServices: [.systemUIServer]
        )
    ]

    static let settingsShortcuts: [SettingsShortcut] = [
        SettingsShortcut(
            id: "reduce-transparency",
            title: "Reduce Transparency (Liquid Glass)",
            subtitle: "Biggest GPU win on Golden Gate 27.0: replaces real-time Liquid Glass blur & refraction with solid surfaces.",
            category: .visuals,
            impact: .high,
            urlString: "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?Seeing_Display",
            buttonLabel: "Open Display",
            liveStatusKeyPath: .reduceTransparency
        ),
        SettingsShortcut(
            id: "liquid-glass-slider",
            title: "Liquid Glass Opacity Slider",
            subtitle: "In Appearance, drag the Liquid Glass slider toward opaque/tinted to dial back translucency without disabling it completely.",
            category: .visuals,
            impact: .high,
            urlString: "x-apple.systempreferences:com.apple.Appearance-Settings.extension",
            buttonLabel: "Open Appearance",
            liveStatusKeyPath: nil
        ),
        SettingsShortcut(
            id: "reduce-motion",
            title: "Reduce Motion",
            subtitle: "Replaces Space swipes, full-screen zooms, and parallax animations with instant cross-fades.",
            category: .animations,
            impact: .high,
            urlString: "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?Seeing_Motion",
            buttonLabel: "Open Motion",
            liveStatusKeyPath: .reduceMotion
        ),
        SettingsShortcut(
            id: "low-power-mode",
            title: "Low Power Mode",
            subtitle: "Caps peak clock boosts to keep your fanless MacBook Air M2 cool and extend battery life.",
            category: .background,
            impact: .high,
            urlString: "x-apple.systempreferences:com.apple.Battery-Settings.extension",
            buttonLabel: "Open Battery",
            liveStatusKeyPath: .lowPowerMode
        ),
        SettingsShortcut(
            id: "login-items",
            title: "Login Items & Background Extensions",
            subtitle: "Disable unneeded launch agents and menu bar helpers that quietly consume CPU and RAM.",
            category: .background,
            impact: .high,
            urlString: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension",
            buttonLabel: "Open Login Items",
            liveStatusKeyPath: nil
        ),
        SettingsShortcut(
            id: "spotlight-categories",
            title: "Spotlight Search & Indexing",
            subtitle: "Uncheck categories you never search to reduce background mds_stores CPU spikes.",
            category: .background,
            impact: .medium,
            urlString: "x-apple.systempreferences:com.apple.Spotlight-Settings.extension",
            buttonLabel: "Open Spotlight",
            liveStatusKeyPath: nil
        )
    ]
}

@MainActor
final class TweakEngine: ObservableObject {
    @Published private(set) var states: [String: Bool] = [:]
    @Published private(set) var pendingServices: Set<AffectedService> = []
    @Published private(set) var logs: [CommandLogEntry] = []
    @Published var autoRestartServices: Bool = true
    @Published private(set) var isBusy: Bool = false

    let tweaks = TweakCatalog.directTweaks
    let shortcuts = TweakCatalog.settingsShortcuts

    init() {
        refreshAllStates()
    }

    var activeCount: Int {
        states.values.filter { $0 }.count
    }

    func refreshAllStates() {
        var next: [String: Bool] = [:]
        for tweak in tweaks {
            next[tweak.id] = isTweakEnabled(tweak)
        }
        self.states = next
    }

    private func isTweakEnabled(_ tweak: DirectTweak) -> Bool {
        for op in tweak.operations {
            let (ok, output) = runProcess("/usr/bin/defaults", arguments: ["read", op.domain, op.key])
            if !ok || !op.optimizedValue.matches(rawOutput: output) {
                return false
            }
        }
        return true
    }

    func setTweak(_ tweak: DirectTweak, enabled: Bool) {
        var touchedServices: Set<AffectedService> = []
        for op in tweak.operations {
            applyOperation(op, enabled: enabled)
        }
        for svc in tweak.affectedServices {
            touchedServices.insert(svc)
        }

        states[tweak.id] = isTweakEnabled(tweak)

        if !touchedServices.isEmpty {
            if autoRestartServices {
                restartServices(touchedServices)
            } else {
                pendingServices.formUnion(touchedServices)
            }
        }
    }

    func applyRecommendedPreset() {
        isBusy = true
        defer { isBusy = false }

        var servicesToRestart: Set<AffectedService> = []
        for tweak in tweaks where tweak.inRecommendedPreset {
            for op in tweak.operations {
                applyOperation(op, enabled: true)
            }
            servicesToRestart.formUnion(tweak.affectedServices)
        }
        refreshAllStates()
        if !servicesToRestart.isEmpty {
            restartServices(servicesToRestart)
        }
    }

    func restoreAppleDefaults() {
        isBusy = true
        defer { isBusy = false }

        var servicesToRestart: Set<AffectedService> = []
        for tweak in tweaks {
            for op in tweak.operations {
                applyOperation(op, enabled: false)
            }
            servicesToRestart.formUnion(tweak.affectedServices)
        }
        refreshAllStates()
        if !servicesToRestart.isEmpty {
            restartServices(servicesToRestart)
        }
    }

    func restartPendingServices() {
        let services = pendingServices.isEmpty ? Set<AffectedService>([.dock, .finder, .systemUIServer]) : pendingServices
        restartServices(services)
        pendingServices.removeAll()
    }

    func openSystemSettings(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        NSWorkspace.shared.open(url)
    }

    private func applyOperation(_ op: DefaultsOperation, enabled: Bool) {
        if enabled {
            let args = ["write", op.domain, op.key, op.optimizedValue.defaultsTypeFlag, op.optimizedValue.cliValue]
            let (ok, output) = runProcess("/usr/bin/defaults", arguments: args)
            appendLog("defaults \(args.joined(separator: " "))", succeeded: ok, note: output)
        } else if let defVal = op.defaultValue {
            let args = ["write", op.domain, op.key, defVal.defaultsTypeFlag, defVal.cliValue]
            let (ok, output) = runProcess("/usr/bin/defaults", arguments: args)
            appendLog("defaults \(args.joined(separator: " "))", succeeded: ok, note: output)
        } else {
            let args = ["delete", op.domain, op.key]
            let (ok, output) = runProcess("/usr/bin/defaults", arguments: args)
            // Deleting an already-unset key returns exit code 1, which is fine
            let benign = !ok && output.localizedCaseInsensitiveContains("does not exist")
            appendLog("defaults \(args.joined(separator: " "))", succeeded: ok || benign, note: benign ? "Already at default" : output)
        }
    }

    private func restartServices(_ services: Set<AffectedService>) {
        for service in services {
            let args = [service.rawValue]
            let (ok, output) = runProcess("/usr/bin/killall", arguments: args)
            appendLog("killall \(service.rawValue)", succeeded: ok, note: ok ? "Restarted \(service.rawValue)" : output)
        }
        pendingServices.subtract(services)
    }

    private func appendLog(_ command: String, succeeded: Bool, note: String) {
        let entry = CommandLogEntry(
            timestamp: Date(),
            command: command,
            succeeded: succeeded,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        logs.insert(entry, at: 0)
        if logs.count > 100 {
            logs.removeLast(logs.count - 100)
        }
    }

    private func runProcess(_ executable: String, arguments: [String]) -> (Bool, String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executable)
        process.arguments = arguments

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        do {
            try process.run()
            process.waitUntilExit()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let output = String(data: data, encoding: .utf8) ?? ""
            return (process.terminationStatus == 0, output)
        } catch {
            return (false, error.localizedDescription)
        }
    }
}

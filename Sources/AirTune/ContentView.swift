import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var monitor: SystemMonitor
    @EnvironmentObject private var engine: TweakEngine

    @State private var selectedCategory: TweakCategory? = .overview
    @State private var showingLogSheet = false
    @State private var confirmReset = false

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detailContent
        }
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    engine.refreshAllStates()
                    monitor.refresh()
                } label: {
                    Label("Refresh", systemImage: "arrow.clockwise")
                }
                .help("Re-read current macOS settings and telemetry")

                Button {
                    engine.restartPendingServices()
                } label: {
                    Label(
                        engine.pendingServices.isEmpty ? "Restart Dock & Finder" : "Apply Pending (\(engine.pendingServices.count))",
                        systemImage: "arrow.triangle.2.circlepath"
                    )
                }
                .help("Restart Dock, Finder, and SystemUIServer so changes take effect")

                Button {
                    showingLogSheet = true
                } label: {
                    Label("Log", systemImage: "terminal")
                }
                .help("View exact defaults commands executed")
            }
        }
        .sheet(isPresented: $showingLogSheet) {
            CommandLogView()
                .environmentObject(engine)
        }
        .alert("Restore Apple Defaults?", isPresented: $confirmReset) {
            Button("Cancel", role: .cancel) {}
            Button("Restore Defaults", role: .destructive) {
                engine.restoreAppleDefaults()
            }
        } message: {
            Text("This reverts all direct tweaks managed by AirTune back to macOS defaults and refreshes Dock & Finder.")
        }
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            List(TweakCategory.allCases, selection: $selectedCategory) { category in
                NavigationLink(value: category) {
                    HStack {
                        Label(category.rawValue, systemImage: category.icon)
                        Spacer()
                        if category != .overview {
                            let count = activeCount(for: category)
                            if count > 0 {
                                Text("\(count)")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.tint.opacity(0.18), in: Capsule())
                                    .foregroundStyle(.tint)
                            }
                        }
                    }
                }
            }
            .listStyle(.sidebar)

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Active Tweaks")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(engine.activeCount) / \(engine.tweaks.count)")
                        .font(.caption.monospacedDigit().weight(.semibold))
                }

                Toggle("Auto-restart Dock/Finder", isOn: $engine.autoRestartServices)
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .font(.caption)
            }
            .padding(12)
        }
        .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 250)
    }

    @ViewBuilder
    private var detailContent: some View {
        switch selectedCategory ?? .overview {
        case .overview:
            OverviewView(confirmReset: $confirmReset)
        case .animations:
            CategoryDetailView(
                category: .animations,
                headerSubtitle: "Trim window, Dock, Finder, and Mission Control animation delays so your MacBook Air feels instant."
            )
        case .visuals:
            CategoryDetailView(
                category: .visuals,
                headerSubtitle: "Dial back GPU-intensive Liquid Glass translucency, tinting, and live compositing overhead on macOS 27."
            )
        case .background:
            CategoryDetailView(
                category: .background,
                headerSubtitle: "Cut background wakeups, unnecessary app restoration, and keep your fanless M2 cool and quiet."
            )
        }
    }

    private func activeCount(for category: TweakCategory) -> Int {
        engine.tweaks
            .filter { $0.category == category }
            .filter { engine.states[$0.id] == true }
            .count
    }
}

private struct OverviewView: View {
    @EnvironmentObject private var monitor: SystemMonitor
    @EnvironmentObject private var engine: TweakEngine
    @Binding var confirmReset: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerBanner
                telemetryGrid
                presetsCard
                goldenGateChecklist
            }
            .padding(24)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var headerBanner: some View {
        HStack(alignment: .center, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(LinearGradient(colors: [.accentColor.opacity(0.85), .accentColor], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 48, height: 48)
                Image(systemName: "wind")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("AirTune")
                    .font(.title2.weight(.bold))
                Text("\(monitor.snapshot.modelName)  •  \(monitor.snapshot.osVersionString)  •  \(Int(round(monitor.snapshot.totalMemoryGB))) GB RAM")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(engine.activeCount) of \(engine.tweaks.count)")
                    .font(.headline.monospacedDigit())
                Text("direct tweaks active")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var telemetryGrid: some View {
        HStack(spacing: 12) {
            TelemetryCard(
                title: "Memory Used",
                value: String(format: "%.1f / %.0f GB", monitor.snapshot.usedMemoryGB, monitor.snapshot.totalMemoryGB),
                icon: "memorychip",
                tint: monitor.snapshot.memoryUsageFraction > 0.85 ? .orange : .blue
            ) {
                ProgressView(value: monitor.snapshot.memoryUsageFraction)
                    .tint(monitor.snapshot.memoryUsageFraction > 0.85 ? .orange : .blue)
            }

            TelemetryCard(
                title: "Thermal State",
                value: thermalLabel(monitor.snapshot.thermalState),
                icon: "thermometer.medium",
                tint: thermalColor(monitor.snapshot.thermalState)
            ) {
                Text(monitor.snapshot.thermalState == .nominal ? "Fanless M2 running cool" : "Elevated heat — consider Low Power Mode")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            TelemetryCard(
                title: "Power",
                value: batteryLabel,
                icon: monitor.snapshot.isCharging ? "battery.100percent.bolt" : "battery.75percent",
                tint: monitor.snapshot.isLowPowerMode ? .yellow : .green
            ) {
                Text(monitor.snapshot.isLowPowerMode ? "Low Power Mode: ON" : "Low Power Mode: OFF")
                    .font(.caption)
                    .foregroundStyle(monitor.snapshot.isLowPowerMode ? .orange : .secondary)
                    .lineLimit(1)
            }
        }
    }

    private var batteryLabel: String {
        if let pct = monitor.snapshot.batteryLevel {
            return "\(pct)%" + (monitor.snapshot.isCharging ? " Charging" : "")
        }
        return "AC Power"
    }

    private var presetsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("One-Click Presets")
                .font(.headline)

            HStack(spacing: 12) {
                Button {
                    engine.applyRecommendedPreset()
                } label: {
                    HStack {
                        Image(systemName: "bolt.circle.fill")
                            .font(.title3)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Snappy & Lean")
                                .font(.subheadline.weight(.semibold))
                            Text("Enable all recommended speed & visual tweaks")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
                .buttonStyle(.plain)
                .disabled(engine.isBusy)

                Button {
                    confirmReset = true
                } label: {
                    HStack {
                        Image(systemName: "arrow.uturn.backward.circle")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Restore Apple Defaults")
                                .font(.subheadline.weight(.semibold))
                            Text("Cleanly revert all managed defaults")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.08))
                    )
                }
                .buttonStyle(.plain)
                .disabled(engine.isBusy)
            }
        }
        .padding(16)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08))
        )
    }

    private var goldenGateChecklist: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("High-Impact macOS 27.0 System Settings")
                    .font(.headline)
                Text("Apple protects these system toggles behind System Settings. AirTune monitors their live state and jumps you straight there.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(engine.shortcuts.prefix(4)) { shortcut in
                SettingsShortcutRow(shortcut: shortcut)
            }
        }
    }

    private func thermalLabel(_ state: ProcessInfo.ThermalState) -> String {
        switch state {
        case .nominal: return "Nominal"
        case .fair: return "Warm"
        case .serious: return "Hot"
        case .critical: return "Critical"
        @unknown default: return "Nominal"
        }
    }

    private func thermalColor(_ state: ProcessInfo.ThermalState) -> Color {
        switch state {
        case .nominal: return .green
        case .fair: return .yellow
        case .serious: return .orange
        case .critical: return .red
        @unknown default: return .green
        }
    }
}

private struct TelemetryCard<Footer: View>: View {
    let title: String
    let value: String
    let icon: String
    let tint: Color
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
            }
            Text(value)
                .font(.title3.weight(.semibold).monospacedDigit())
            footer
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08))
        )
    }
}

private struct CategoryDetailView: View {
    @EnvironmentObject private var engine: TweakEngine
    let category: TweakCategory
    let headerSubtitle: String

    private var categoryTweaks: [DirectTweak] {
        engine.tweaks.filter { $0.category == category }
    }

    private var categoryShortcuts: [SettingsShortcut] {
        engine.shortcuts.filter { $0.category == category }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(category.rawValue)
                        .font(.title2.weight(.bold))
                    Text(headerSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if !categoryTweaks.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Direct Tweaks")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)

                        ForEach(categoryTweaks) { tweak in
                            DirectTweakRow(tweak: tweak)
                        }
                    }
                }

                if !categoryShortcuts.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("System Settings Controls")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                            .padding(.top, 6)

                        ForEach(categoryShortcuts) { shortcut in
                            SettingsShortcutRow(shortcut: shortcut)
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

private struct DirectTweakRow: View {
    @EnvironmentObject private var engine: TweakEngine
    let tweak: DirectTweak

    private var isOnBinding: Binding<Bool> {
        Binding(
            get: { engine.states[tweak.id] ?? false },
            set: { newValue in
                engine.setTweak(tweak, enabled: newValue)
            }
        )
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(tweak.title)
                        .font(.subheadline.weight(.semibold))
                    ImpactBadge(level: tweak.impact)
                }
                Text(tweak.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: isOnBinding)
                .labelsHidden()
                .toggleStyle(.switch)
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08))
        )
    }
}

private struct SettingsShortcutRow: View {
    @EnvironmentObject private var monitor: SystemMonitor
    @EnvironmentObject private var engine: TweakEngine
    let shortcut: SettingsShortcut

    private var liveStatus: Bool? {
        switch shortcut.liveStatusKeyPath {
        case .reduceTransparency: return monitor.snapshot.reduceTransparency
        case .reduceMotion: return monitor.snapshot.reduceMotion
        case .increaseContrast: return monitor.snapshot.increaseContrast
        case .lowPowerMode: return monitor.snapshot.isLowPowerMode
        case .none: return nil
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(shortcut.title)
                        .font(.subheadline.weight(.semibold))
                    ImpactBadge(level: shortcut.impact)
                    if let status = liveStatus {
                        Text(status ? "ON" : "OFF")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background((status ? Color.green : Color.secondary).opacity(0.16), in: Capsule())
                            .foregroundStyle(status ? .green : .secondary)
                    }
                }
                Text(shortcut.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(shortcut.buttonLabel) {
                engine.openSystemSettings(shortcut.urlString)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08))
        )
    }
}

private struct ImpactBadge: View {
    let level: ImpactLevel

    private var color: Color {
        switch level {
        case .high: return .orange
        case .medium: return .blue
        case .snappy: return .purple
        }
    }

    var body: some View {
        Text(level.rawValue)
            .font(.caption2.weight(.medium))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.14), in: Capsule())
            .foregroundStyle(color)
    }
}

private struct CommandLogView: View {
    @EnvironmentObject private var engine: TweakEngine
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Command Activity Log")
                    .font(.headline)
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }

            if engine.logs.isEmpty {
                ContentUnavailableView(
                    "No Changes Yet",
                    systemImage: "terminal",
                    description: Text("Toggle any setting or apply a preset to see the exact macOS defaults commands run.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(engine.logs) { entry in
                    VStack(alignment: .leading, spacing: 3) {
                        HStack {
                            Image(systemName: entry.succeeded ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(entry.succeeded ? .green : .orange)
                            Text(entry.command)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                        }
                        if !entry.note.isEmpty {
                            Text(entry.note)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .padding(18)
        .frame(width: 560, height: 380)
    }
}

import Foundation
import AppKit
import IOKit.ps

struct SystemSnapshot: Sendable {
    var modelName: String = "MacBook Air"
    var osVersionString: String = ""
    var totalMemoryGB: Double = 0
    var usedMemoryGB: Double = 0
    var memoryUsageFraction: Double = 0
    var thermalState: ProcessInfo.ThermalState = .nominal
    var isLowPowerMode: Bool = false
    var reduceTransparency: Bool = false
    var reduceMotion: Bool = false
    var increaseContrast: Bool = false
    var batteryLevel: Int? = nil
    var isCharging: Bool = false
    var isOnBattery: Bool = false
}

@MainActor
final class SystemMonitor: ObservableObject {
    @Published private(set) var snapshot = SystemSnapshot()
    private var refreshTask: Task<Void, Never>?

    init() {
        refresh()
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled else { break }
                self?.refresh()
            }
        }
    }

    deinit {
        refreshTask?.cancel()
    }

    func refresh() {
        var next = SystemSnapshot()
        next.modelName = Self.readHardwareModel()
        let v = ProcessInfo.processInfo.operatingSystemVersion
        next.osVersionString = "macOS \(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")

        let mem = Self.readMemoryStats()
        next.totalMemoryGB = mem.totalGB
        next.usedMemoryGB = mem.usedGB
        next.memoryUsageFraction = mem.totalGB > 0 ? min(max(mem.usedGB / mem.totalGB, 0), 1) : 0

        next.thermalState = ProcessInfo.processInfo.thermalState
        next.isLowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled

        let ws = NSWorkspace.shared
        next.reduceTransparency = ws.accessibilityDisplayShouldReduceTransparency
        next.reduceMotion = ws.accessibilityDisplayShouldReduceMotion
        next.increaseContrast = ws.accessibilityDisplayShouldIncreaseContrast

        let battery = Self.readBatteryInfo()
        next.batteryLevel = battery.level
        next.isCharging = battery.isCharging
        next.isOnBattery = battery.isOnBattery

        self.snapshot = next
    }

    private static func readHardwareModel() -> String {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        guard size > 0 else { return "Mac" }
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.model", &buffer, &size, nil, 0)
        let bytes = buffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }
        let raw = String(decoding: bytes, as: UTF8.self)
        if raw.hasPrefix("Mac14,2") || raw.hasPrefix("Mac14,15") {
            return "MacBook Air (M2)"
        }
        return raw.isEmpty ? "Mac" : raw
    }

    private static func readMemoryStats() -> (usedGB: Double, totalGB: Double) {
        let totalBytes = Double(ProcessInfo.processInfo.physicalMemory)
        let totalGB = totalBytes / 1_073_741_824.0

        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let hostPort = mach_host_self()
        let result = withUnsafeMutablePointer(to: &stats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(hostPort, HOST_VM_INFO64, intPtr, &count)
            }
        }

        guard result == KERN_SUCCESS else {
            return (0, totalGB)
        }

        var pageSize: vm_size_t = 0
        host_page_size(hostPort, &pageSize)
        let page = Double(pageSize)
        let active = Double(stats.active_count) * page
        let wired = Double(stats.wire_count) * page
        let compressed = Double(stats.compressor_page_count) * page
        let usedGB = (active + wired + compressed) / 1_073_741_824.0
        return (usedGB, totalGB)
    }

    private static func readBatteryInfo() -> (level: Int?, isCharging: Bool, isOnBattery: Bool) {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            return (nil, false, false)
        }

        for source in list {
            guard let desc = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any] else {
                continue
            }
            if let current = desc[kIOPSCurrentCapacityKey as String] as? Int,
               let maxCap = desc[kIOPSMaxCapacityKey as String] as? Int,
               maxCap > 0 {
                let pct = Int((Double(current) / Double(maxCap)) * 100.0)
                let charging = (desc[kIOPSIsChargingKey as String] as? Bool) ?? false
                let state = (desc[kIOPSPowerSourceStateKey as String] as? String) ?? ""
                return (pct, charging, state == (kIOPSBatteryPowerValue as String))
            }
        }
        return (nil, false, false)
    }
}

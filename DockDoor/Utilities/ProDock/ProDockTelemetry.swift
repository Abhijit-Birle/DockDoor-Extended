import AppKit
import Combine
import Darwin
import Defaults
import EventKit
import Foundation
import IOKit.ps

struct ProcessResourceStats: Equatable {
    let cpuPercent: Double
    let memoryMB: Double

    var formattedSummary: String {
        String(format: "%.0f%% CPU · %.0f MB", cpuPercent, memoryMB)
    }
}

enum ProcessStatsSampler {
    private static var previousSamples: [pid_t: (totalTimeNs: UInt64, timestamp: TimeInterval)] = [:]
    private static let lock = NSLock()

    static func sample(pid: pid_t) -> ProcessResourceStats? {
        var taskInfo = proc_taskinfo()
        let size = Int32(MemoryLayout<proc_taskinfo>.stride)
        let result = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &taskInfo, size)
        guard result == size else { return nil }

        let memoryMB = Double(taskInfo.pti_resident_size) / (1024.0 * 1024.0)
        let totalTimeNs = taskInfo.pti_total_user + taskInfo.pti_total_system
        let now = ProcessInfo.processInfo.systemUptime

        lock.lock()
        defer { lock.unlock() }

        var cpuPercent = 0.0
        if let prev = previousSamples[pid], now > prev.timestamp {
            let dt = now - prev.timestamp
            let dCpuNs = totalTimeNs >= prev.totalTimeNs ? Double(totalTimeNs - prev.totalTimeNs) : 0
            cpuPercent = min(999.0, max(0.0, (dCpuNs / (dt * 1_000_000_000.0)) * 100.0))
        }
        previousSamples[pid] = (totalTimeNs, now)

        return ProcessResourceStats(cpuPercent: cpuPercent, memoryMB: memoryMB)
    }

    static func sampleSystemCPUAndMemory() -> (cpuPercent: Double, memoryPercent: Double) {
        var cpuLoad = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.stride / MemoryLayout<integer_t>.stride)
        let cpuResult = withUnsafeMutablePointer(to: &cpuLoad) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }

        var cpuPercent = 0.0
        if cpuResult == KERN_SUCCESS {
            let user = Double(cpuLoad.cpu_ticks.0)
            let system = Double(cpuLoad.cpu_ticks.1)
            let idle = Double(cpuLoad.cpu_ticks.2)
            let nice = Double(cpuLoad.cpu_ticks.3)
            let total = user + system + idle + nice
            if total > 0 {
                cpuPercent = ((user + system + nice) / total) * 100.0
            }
        }

        var vmStats = vm_statistics64()
        var vmCount = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.stride / MemoryLayout<integer_t>.stride)
        let vmResult = withUnsafeMutablePointer(to: &vmStats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(vmCount)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &vmCount)
            }
        }

        var memPercent = 0.0
        if vmResult == KERN_SUCCESS {
            let pageSize = Double(vm_kernel_page_size)
            let active = Double(vmStats.active_count) * pageSize
            let wired = Double(vmStats.wire_count) * pageSize
            let compressed = Double(vmStats.compressor_page_count) * pageSize
            let used = active + wired + compressed
            let total = Double(ProcessInfo.processInfo.physicalMemory)
            if total > 0 {
                memPercent = min(100.0, (used / total) * 100.0)
            }
        }

        return (cpuPercent, memPercent)
    }

    static func sampleBattery() -> (percent: Int, isCharging: Bool, hasBattery: Bool) {
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef],
              !sources.isEmpty
        else {
            return (100, false, false)
        }

        for source in sources {
            guard let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any],
                  let capacity = info[kIOPSCurrentCapacityKey as String] as? Int
            else { continue }
            let isCharging = (info[kIOPSIsChargingKey as String] as? Bool) ?? false
            return (capacity, isCharging, true)
        }
        return (100, false, false)
    }
}

@MainActor
final class ProDockWidgetService: ObservableObject {
    @Published var now = Date()
    @Published var systemCPU: Double = 0
    @Published var systemMemory: Double = 0
    @Published var batteryPercent: Int = 100
    @Published var isCharging: Bool = false
    @Published var hasBattery: Bool = false

    @Published var pomodoroRunning: Bool = false
    @Published var pomodoroIsBreak: Bool = false
    @Published var pomodoroRemainingSeconds: Int = 25 * 60

    @Published var clipboardHistory: [String] = []
    @Published var nextEventSummary: String?

    private var timer: Timer?
    private var lastPasteboardCount: Int = NSPasteboard.general.changeCount
    private let eventStore = EKEventStore()

    init() {
        refreshAll()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.tick()
            }
        }
    }

    deinit {
        timer?.invalidate()
    }

    private func tick() {
        now = Date()

        if pomodoroRunning {
            if pomodoroRemainingSeconds > 0 {
                pomodoroRemainingSeconds -= 1
            } else {
                pomodoroIsBreak.toggle()
                pomodoroRemainingSeconds = pomodoroIsBreak ? 5 * 60 : 25 * 60
                pomodoroRunning = false
                NSSound.beep()
            }
        }

        let currentChange = NSPasteboard.general.changeCount
        if currentChange != lastPasteboardCount {
            lastPasteboardCount = currentChange
            if let text = NSPasteboard.general.string(forType: .string)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                !text.isEmpty
            {
                clipboardHistory.removeAll { $0 == text }
                clipboardHistory.insert(text, at: 0)
                if clipboardHistory.count > 20 {
                    clipboardHistory = Array(clipboardHistory.prefix(20))
                }
            }
        }

        if Int(now.timeIntervalSince1970) % 3 == 0 {
            refreshSystemMetrics()
        }
    }

    func refreshAll() {
        refreshSystemMetrics()
        refreshNextCalendarEvent()
    }

    private func refreshSystemMetrics() {
        let sys = ProcessStatsSampler.sampleSystemCPUAndMemory()
        systemCPU = sys.cpuPercent
        systemMemory = sys.memoryPercent

        let bat = ProcessStatsSampler.sampleBattery()
        batteryPercent = bat.percent
        isCharging = bat.isCharging
        hasBattery = bat.hasBattery
    }

    func refreshNextCalendarEvent() {
        let status = EKEventStore.authorizationStatus(for: .event)
        let isAuthorized: Bool = if #available(macOS 14.0, *) {
            status == .fullAccess || status == .authorized
        } else {
            status == .authorized
        }
        guard isAuthorized else {
            nextEventSummary = nil
            return
        }
        let start = Date()
        let end = Calendar.current.date(byAdding: .hour, value: 12, to: start) ?? start
        let predicate = eventStore.predicateForEvents(withStart: start, end: end, calendars: nil)
        let events = eventStore.events(matching: predicate)
            .filter { !$0.isAllDay && $0.endDate > start }
            .sorted { $0.startDate < $1.startDate }

        if let next = events.first {
            let formatter = DateFormatter()
            formatter.timeStyle = .short
            nextEventSummary = "\(formatter.string(from: next.startDate)) · \(next.title ?? "")"
        } else {
            nextEventSummary = nil
        }
    }

    func togglePomodoro() {
        pomodoroRunning.toggle()
    }

    func resetPomodoro() {
        pomodoroRunning = false
        pomodoroRemainingSeconds = pomodoroIsBreak ? 5 * 60 : 25 * 60
    }

    func switchPomodoroMode() {
        pomodoroRunning = false
        pomodoroIsBreak.toggle()
        pomodoroRemainingSeconds = pomodoroIsBreak ? 5 * 60 : 25 * 60
    }

    func copyToClipboard(_ text: String) {
        let pb = NSPasteboard.general
        pb.clearContents()
        pb.setString(text, forType: .string)
        lastPasteboardCount = pb.changeCount
    }

    func clearClipboardHistory() {
        clipboardHistory.removeAll()
    }
}

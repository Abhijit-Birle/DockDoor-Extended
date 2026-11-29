import AppKit
import Defaults
import SwiftUI

struct ProDockWidgetStrip: View {
    @ObservedObject var state: ProDockState
    @ObservedObject var service: ProDockWidgetService
    let edge: ProDockEdge
    let iconSize: CGFloat

    @Default(.proDockProfiles) private var profiles
    @Default(.proDockActiveProfileID) private var activeProfileID
    @State private var openWidget: ProDockWidgetKind?

    private var widgets: [ProDockWidgetKind] {
        state.effectiveEnabledWidgets
    }

    var body: some View {
        Group {
            if edge.isHorizontal {
                HStack(spacing: 6) {
                    stripContents
                }
            } else {
                VStack(spacing: 6) {
                    stripContents
                }
            }
        }
        .onChange(of: openWidget) { newValue in
            state.isPopoverPresented = (newValue != nil)
        }
    }

    @ViewBuilder
    private var stripContents: some View {
        if !profiles.isEmpty {
            ProDockProfileChip(state: state, profiles: profiles, activeProfileID: activeProfileID, edge: edge)
        }

        ForEach(widgets) { widget in
            widgetTile(for: widget)
                .popover(isPresented: Binding(
                    get: { openWidget == widget },
                    set: { if !$0 { openWidget = nil } }
                )) {
                    widgetPopover(for: widget)
                }
        }
    }

    @ViewBuilder
    private func widgetTile(for kind: ProDockWidgetKind) -> some View {
        Button {
            openWidget = (openWidget == kind) ? nil : kind
        } label: {
            widgetTileLabel(for: kind)
                .frame(height: edge.isHorizontal ? max(38, iconSize * 0.85) : nil)
                .frame(width: edge.isHorizontal ? nil : max(44, iconSize * 0.92))
                .padding(.horizontal, edge.isHorizontal ? 8 : 4)
                .padding(.vertical, edge.isHorizontal ? 4 : 6)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color.primary.opacity(0.08))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.primary.opacity(0.12), lineWidth: 0.5)
                        )
                )
        }
        .buttonStyle(.plain)
        .help(kind.displayName)
    }

    @ViewBuilder
    private func widgetTileLabel(for kind: ProDockWidgetKind) -> some View {
        switch kind {
        case .clock:
            VStack(spacing: 1) {
                Text(service.now, format: .dateTime.hour().minute())
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(service.now, format: .dateTime.weekday(.abbreviated).day())
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        case .systemStats:
            VStack(spacing: 2) {
                HStack(spacing: 3) {
                    Image(systemName: "cpu")
                        .font(.system(size: 9))
                    Text("\(Int(service.systemCPU.rounded()))%")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                HStack(spacing: 3) {
                    Image(systemName: "memorychip")
                        .font(.system(size: 9))
                    Text("\(Int(service.systemMemory.rounded()))%")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
        case .battery:
            VStack(spacing: 1) {
                Image(systemName: service.isCharging ? "battery.100.bolt" : "battery.75")
                    .font(.system(size: 12))
                    .foregroundStyle(service.batteryPercent <= 20 && !service.isCharging ? .red : .primary)
                Text("\(service.batteryPercent)%")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
        case .nowPlaying:
            VStack(spacing: 1) {
                Image(systemName: MediaRemoteService.shared.isPlaying ? "waveform" : "music.note")
                    .font(.system(size: 12))
                    .foregroundStyle(MediaRemoteService.shared.isPlaying ? Color.accentColor : .primary)
                Text(MediaRemoteService.shared.title.isEmpty ? String(localized: "Media") : MediaRemoteService.shared.title)
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(1)
                    .frame(maxWidth: 64)
            }
        case .calendar:
            VStack(spacing: 1) {
                Image(systemName: "calendar")
                    .font(.system(size: 11))
                Text(service.nextEventSummary ?? String(localized: "Clear"))
                    .font(.system(size: 9, weight: .medium))
                    .lineLimit(1)
                    .frame(maxWidth: 64)
            }
        case .pomodoro:
            VStack(spacing: 1) {
                Image(systemName: service.pomodoroIsBreak ? "cup.and.saucer.fill" : "timer")
                    .font(.system(size: 11))
                    .foregroundStyle(service.pomodoroRunning ? Color.accentColor : .primary)
                Text(formatSeconds(service.pomodoroRemainingSeconds))
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
        case .quickNotes:
            VStack(spacing: 1) {
                Image(systemName: "note.text")
                    .font(.system(size: 12))
                Text(String(localized: "Notes"))
                    .font(.system(size: 9, weight: .medium))
            }
        case .clipboard:
            VStack(spacing: 1) {
                Image(systemName: "doc.on.clipboard")
                    .font(.system(size: 12))
                Text("\(service.clipboardHistory.count)")
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
        }
    }

    @ViewBuilder
    private func widgetPopover(for kind: ProDockWidgetKind) -> some View {
        switch kind {
        case .clock:
            ClockWidgetPopover(now: service.now)
        case .systemStats:
            SystemStatsWidgetPopover(service: service)
        case .battery:
            BatteryWidgetPopover(service: service)
        case .nowPlaying:
            NowPlayingWidgetPopover()
        case .calendar:
            CalendarWidgetPopover(service: service)
        case .pomodoro:
            PomodoroWidgetPopover(service: service)
        case .quickNotes:
            QuickNotesWidgetPopover()
        case .clipboard:
            ClipboardWidgetPopover(service: service) {
                openWidget = nil
            }
        }
    }

    private func formatSeconds(_ total: Int) -> String {
        let m = total / 60
        let s = total % 60
        return String(format: "%02d:%02d", m, s)
    }
}

private struct ProDockProfileChip: View {
    @ObservedObject var state: ProDockState
    let profiles: [ProDockProfile]
    let activeProfileID: UUID?
    let edge: ProDockEdge

    var body: some View {
        Menu {
            Button(String(localized: "Default Dock")) {
                state.switchToProfile(nil)
            }
            Divider()
            ForEach(profiles) { profile in
                Button {
                    state.switchToProfile(profile.id)
                } label: {
                    Label(profile.name, systemImage: profile.icon)
                }
            }
        } label: {
            let active = profiles.first(where: { $0.id == activeProfileID })
            HStack(spacing: 4) {
                Image(systemName: active?.icon ?? "dock.rectangle")
                    .font(.system(size: 11))
                if edge.isHorizontal {
                    Text(active?.name ?? String(localized: "Default"))
                        .font(.system(size: 10, weight: .medium))
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(Color.accentColor.opacity(0.16))
                    .overlay(Capsule().stroke(Color.accentColor.opacity(0.3), lineWidth: 0.5))
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
        .help(String(localized: "Switch Dock Profile"))
    }
}

private struct ClockWidgetPopover: View {
    let now: Date

    private var dayProgress: Double {
        let cal = Calendar.current
        let start = cal.startOfDay(for: now)
        return min(1.0, max(0.0, now.timeIntervalSince(start) / 86400.0))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(now, format: .dateTime.hour().minute().second())
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text(now, format: .dateTime.weekday(.wide).month(.wide).day().year())
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Divider()
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(String(localized: "Day Progress"))
                        .font(.caption)
                    Spacer()
                    Text("\(Int(dayProgress * 100))%")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: dayProgress)
            }
        }
        .padding(14)
        .frame(width: 240)
    }
}

private struct SystemStatsWidgetPopover: View {
    @ObservedObject var service: ProDockWidgetService

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "System Monitor"))
                .font(.headline)
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(String(localized: "CPU Usage"))
                    Spacer()
                    Text(String(format: "%.1f%%", service.systemCPU))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: min(1.0, service.systemCPU / 100.0))

                HStack {
                    Text(String(localized: "Memory Pressure"))
                    Spacer()
                    Text(String(format: "%.1f%%", service.systemMemory))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: min(1.0, service.systemMemory / 100.0))
            }
            Divider()
            Button(String(localized: "Open Activity Monitor")) {
                NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
            }
            .buttonStyle(.link)
        }
        .padding(14)
        .frame(width: 250)
    }
}

private struct BatteryWidgetPopover: View {
    @ObservedObject var service: ProDockWidgetService

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "Power & Battery"))
                .font(.headline)
            Divider()
            if service.hasBattery {
                HStack {
                    Image(systemName: service.isCharging ? "bolt.fill" : "battery.100")
                        .foregroundStyle(service.isCharging ? .green : .primary)
                    Text("\(service.batteryPercent)%")
                        .font(.title2.bold().monospacedDigit())
                    Spacer()
                    Text(service.isCharging ? String(localized: "Charging") : String(localized: "On Battery"))
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: Double(service.batteryPercent) / 100.0)
            } else {
                Text(String(localized: "AC Power (Desktop Mac)"))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(width: 230)
    }
}

private struct NowPlayingWidgetPopover: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(String(localized: "Now Playing"))
                .font(.headline)
            Divider()
            let media = MediaRemoteService.shared
            if media.title.isEmpty {
                Text(String(localized: "Nothing playing right now"))
                    .foregroundStyle(.secondary)
            } else {
                Text(media.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(2)
                if !media.artist.isEmpty {
                    Text(media.artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            HStack(spacing: 16) {
                Button { MediaRemoteService.shared.previousTrack() } label: {
                    Image(systemName: "backward.fill")
                }
                Button { MediaRemoteService.shared.togglePlayPause() } label: {
                    Image(systemName: media.isPlaying ? "pause.fill" : "play.fill")
                }
                Button { MediaRemoteService.shared.nextTrack() } label: {
                    Image(systemName: "forward.fill")
                }
            }
            .buttonStyle(.bordered)
            .frame(maxWidth: .infinity)
        }
        .padding(14)
        .frame(width: 250)
    }
}

private struct CalendarWidgetPopover: View {
    @ObservedObject var service: ProDockWidgetService

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "Upcoming"))
                .font(.headline)
            Divider()
            if let summary = service.nextEventSummary {
                Text(summary)
                    .font(.subheadline)
            } else {
                Text(String(localized: "No upcoming events in the next 12 hours."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(String(localized: "Open Calendar")) {
                NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Calendar.app"))
            }
            .buttonStyle(.link)
        }
        .padding(14)
        .frame(width: 250)
        .onAppear { service.refreshNextCalendarEvent() }
    }
}

private struct PomodoroWidgetPopover: View {
    @ObservedObject var service: ProDockWidgetService

    var body: some View {
        VStack(spacing: 10) {
            Text(service.pomodoroIsBreak ? String(localized: "Break Time") : String(localized: "Focus Session"))
                .font(.headline)
            Text(String(format: "%02d:%02d", service.pomodoroRemainingSeconds / 60, service.pomodoroRemainingSeconds % 60))
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .monospacedDigit()
            HStack(spacing: 8) {
                Button(service.pomodoroRunning ? String(localized: "Pause") : String(localized: "Start")) {
                    service.togglePomodoro()
                }
                .buttonStyle(.borderedProminent)

                Button(String(localized: "Reset")) {
                    service.resetPomodoro()
                }
                .buttonStyle(.bordered)

                Button(service.pomodoroIsBreak ? String(localized: "Focus") : String(localized: "Break")) {
                    service.switchPomodoroMode()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(14)
        .frame(width: 250)
    }
}

private struct QuickNotesWidgetPopover: View {
    @Default(.proDockQuickNotesText) private var notesText

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(localized: "Quick Notes"))
                    .font(.headline)
                Spacer()
                if !notesText.isEmpty {
                    Button(String(localized: "Clear")) {
                        notesText = ""
                    }
                    .buttonStyle(.link)
                }
            }
            TextEditor(text: $notesText)
                .font(.callout)
                .frame(width: 260, height: 150)
                .scrollContentBackground(.hidden)
                .padding(6)
                .background(RoundedRectangle(cornerRadius: 8).fill(Color.primary.opacity(0.06)))
        }
        .padding(12)
    }
}

private struct ClipboardWidgetPopover: View {
    @ObservedObject var service: ProDockWidgetService
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(String(localized: "Clipboard History"))
                    .font(.headline)
                Spacer()
                if !service.clipboardHistory.isEmpty {
                    Button(String(localized: "Clear")) {
                        service.clearClipboardHistory()
                    }
                    .buttonStyle(.link)
                }
            }
            Divider()
            if service.clipboardHistory.isEmpty {
                Text(String(localized: "Copied text will appear here."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(service.clipboardHistory.enumerated()), id: \.offset) { _, clip in
                            Button {
                                service.copyToClipboard(clip)
                                onDismiss()
                            } label: {
                                Text(clip)
                                    .font(.caption)
                                    .lineLimit(2)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(6)
                                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.05)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 240)
            }
        }
        .padding(12)
        .frame(width: 280)
    }
}

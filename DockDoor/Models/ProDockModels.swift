import AppKit
import Defaults
import Foundation

enum ProDockEdge: String, CaseIterable, Codable, Defaults.Serializable, Identifiable {
    case bottom
    case left
    case right

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .bottom: String(localized: "Bottom", comment: "Pro Dock edge position")
        case .left: String(localized: "Left", comment: "Pro Dock edge position")
        case .right: String(localized: "Right", comment: "Pro Dock edge position")
        }
    }

    var isHorizontal: Bool {
        self == .bottom
    }

    var dockPosition: DockPosition {
        switch self {
        case .bottom: .bottom
        case .left: .left
        case .right: .right
        }
    }

    var screenReservationEdge: ScreenReservationEdge {
        switch self {
        case .bottom: .bottom
        case .left: .left
        case .right: .right
        }
    }
}

enum ProDockDisplayMode: String, CaseIterable, Defaults.Serializable, Identifiable {
    case allDisplays
    case primaryOnly
    case customPerDisplay

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .allDisplays: String(localized: "All Displays", comment: "Pro Dock display mode")
        case .primaryOnly: String(localized: "Primary Display Only", comment: "Pro Dock display mode")
        case .customPerDisplay: String(localized: "Custom per Display", comment: "Pro Dock display mode")
        }
    }
}

struct ProDockDisplayConfig: Codable, Hashable, Defaults.Serializable, Identifiable {
    var id: String { screenIdentifier }
    var screenIdentifier: String
    var enabled: Bool
    var edge: ProDockEdge
    var profileID: UUID?
}

enum ProDockWidgetKind: String, CaseIterable, Codable, Defaults.Serializable, Identifiable {
    case clock
    case systemStats
    case battery
    case nowPlaying
    case calendar
    case pomodoro
    case quickNotes
    case clipboard

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .clock: String(localized: "Clock & Day Progress", comment: "Pro Dock widget")
        case .systemStats: String(localized: "CPU & Memory", comment: "Pro Dock widget")
        case .battery: String(localized: "Battery", comment: "Pro Dock widget")
        case .nowPlaying: String(localized: "Now Playing", comment: "Pro Dock widget")
        case .calendar: String(localized: "Next Event", comment: "Pro Dock widget")
        case .pomodoro: String(localized: "Pomodoro Timer", comment: "Pro Dock widget")
        case .quickNotes: String(localized: "Quick Notes", comment: "Pro Dock widget")
        case .clipboard: String(localized: "Clipboard History", comment: "Pro Dock widget")
        }
    }

    var systemImage: String {
        switch self {
        case .clock: "clock.fill"
        case .systemStats: "cpu"
        case .battery: "battery.100"
        case .nowPlaying: "music.note"
        case .calendar: "calendar"
        case .pomodoro: "timer"
        case .quickNotes: "note.text"
        case .clipboard: "doc.on.clipboard"
        }
    }
}

enum ProDockWidgetPlacement: String, CaseIterable, Codable, Defaults.Serializable, Identifiable {
    case leading
    case trailing

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .leading: String(localized: "Start of Dock", comment: "Widget placement")
        case .trailing: String(localized: "End of Dock", comment: "Widget placement")
        }
    }
}

struct ProDockProfile: Codable, Hashable, Defaults.Serializable, Identifiable {
    var id: UUID
    var name: String
    var icon: String
    var pinnedApps: [ProDockPinnedApp]
    var pinnedFolders: [ProDockPinnedFolder]
    var enabledWidgets: [ProDockWidgetKind]
    var triggerBundleIdentifiers: [String]

    init(
        id: UUID = UUID(),
        name: String,
        icon: String = "dock.rectangle",
        pinnedApps: [ProDockPinnedApp] = [],
        pinnedFolders: [ProDockPinnedFolder] = [],
        enabledWidgets: [ProDockWidgetKind] = [.clock, .systemStats, .pomodoro],
        triggerBundleIdentifiers: [String] = []
    ) {
        self.id = id
        self.name = name
        self.icon = icon
        self.pinnedApps = pinnedApps
        self.pinnedFolders = pinnedFolders
        self.enabledWidgets = enabledWidgets
        self.triggerBundleIdentifiers = triggerBundleIdentifiers
    }
}

struct ProDockPinnedApp: Codable, Hashable, Defaults.Serializable, Identifiable {
    var id: String { bundleIdentifier }
    var bundleIdentifier: String
    var appName: String
    var appPath: String
}

struct ProDockPinnedFolder: Codable, Hashable, Defaults.Serializable, Identifiable {
    var id: UUID
    var path: String
    var name: String

    init(id: UUID = UUID(), path: String, name: String) {
        self.id = id
        self.path = path
        self.name = name
    }
}

struct ProDockFileTrayItem: Codable, Hashable, Defaults.Serializable, Identifiable {
    var id: UUID
    var path: String
    var name: String
    var addedAt: Date

    init(id: UUID = UUID(), path: String, name: String, addedAt: Date = Date()) {
        self.id = id
        self.path = path
        self.name = name
        self.addedAt = addedAt
    }
}

struct ProDockAppEntry: Identifiable, Equatable {
    var id: String { bundleIdentifier }
    let bundleIdentifier: String
    let appName: String
    let appURL: URL?
    let isPinned: Bool
    let isRunning: Bool
    let isActive: Bool
    let isHidden: Bool
    let runningApplication: NSRunningApplication?
}

enum ProDockPlistImporter {
    static func importFromNativeDock() -> (apps: [ProDockPinnedApp], folders: [ProDockPinnedFolder]) {
        let plistURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Preferences/com.apple.dock.plist")

        guard let data = try? Data(contentsOf: plistURL),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
        else {
            return ([], [])
        }

        var apps: [ProDockPinnedApp] = []
        var seenBundleIds = Set<String>()

        if let persistentApps = plist["persistent-apps"] as? [[String: Any]] {
            for entry in persistentApps {
                guard let tileData = entry["tile-data"] as? [String: Any],
                      let fileData = tileData["file-data"] as? [String: Any],
                      let urlString = fileData["_CFURLString"] as? String,
                      let url = URL(string: urlString)
                else { continue }

                let path = url.path
                guard FileManager.default.fileExists(atPath: path),
                      let bundle = Bundle(url: url),
                      let bundleId = bundle.bundleIdentifier,
                      !seenBundleIds.contains(bundleId)
                else { continue }

                seenBundleIds.insert(bundleId)
                let label = (tileData["file-label"] as? String)
                    ?? FileManager.default.displayName(atPath: path)
                apps.append(ProDockPinnedApp(bundleIdentifier: bundleId, appName: label, appPath: path))
            }
        }

        var folders: [ProDockPinnedFolder] = []
        var seenPaths = Set<String>()

        if let persistentOthers = plist["persistent-others"] as? [[String: Any]] {
            for entry in persistentOthers {
                guard let tileData = entry["tile-data"] as? [String: Any],
                      let fileData = tileData["file-data"] as? [String: Any],
                      let urlString = fileData["_CFURLString"] as? String,
                      let url = URL(string: urlString)
                else { continue }

                let path = url.path
                var isDir: ObjCBool = false
                guard FileManager.default.fileExists(atPath: path, isDirectory: &isDir),
                      isDir.boolValue,
                      !seenPaths.contains(path)
                else { continue }

                seenPaths.insert(path)
                let label = (tileData["file-label"] as? String)
                    ?? FileManager.default.displayName(atPath: path)
                folders.append(ProDockPinnedFolder(path: path, name: label))
            }
        }

        return (apps, folders)
    }
}

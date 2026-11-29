import AppKit
import Defaults
import SwiftUI
import UniformTypeIdentifiers

private struct ProDockItemCenterPreferenceKey: PreferenceKey {
    static var defaultValue: [String: CGFloat] = [:]
    static func reduce(value: inout [String: CGFloat], nextValue: () -> [String: CGFloat]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct ProDockView: View {
    @ObservedObject var state: ProDockState
    let screen: NSScreen
    let edge: ProDockEdge
    let onPreferredSizeChange: (CGSize) -> Void

    @Default(.proDockIconSize) private var iconSize
    @Default(.proDockMagnificationEnabled) private var magnificationEnabled
    @Default(.proDockMagnificationScale) private var magnificationScale
    @Default(.proDockShowRunningIndicator) private var showRunningIndicator
    @Default(.proDockShowTrash) private var showTrash
    @Default(.proDockShowFileTray) private var showFileTray
    @Default(.proDockCornerRadius) private var cornerRadius
    @Default(.proDockWidgetPlacement) private var widgetPlacement

    @State private var pointerLocation: CGPoint?
    @State private var itemCenters: [String: CGFloat] = [:]
    @State private var openFolderID: UUID?
    @State private var isFileTrayOpen = false
    @State private var isDropTargeted = false

    private let dockSpaceName = "ProDockCoordinateSpace"

    var body: some View {
        dockLayout
            .padding(edge.isHorizontal ? EdgeInsets(top: 10, leading: 14, bottom: 12, trailing: 14) : EdgeInsets(top: 14, leading: 10, bottom: 14, trailing: 10))
            .background { dockBackground }
            .overlay {
                if isDropTargeted {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(Color.accentColor, lineWidth: 2)
                }
            }
            .padding(EdgeInsets(
                top: edge == .bottom ? 40 : 10,
                leading: edge == .right ? 40 : 10,
                bottom: edge == .bottom ? 6 : 10,
                trailing: edge == .left ? 40 : 10
            ))
            .coordinateSpace(name: dockSpaceName)
            .onPreferenceChange(ProDockItemCenterPreferenceKey.self) { centers in
                itemCenters = centers
            }
            .onContinuousHover { phase in
                switch phase {
                case let .active(location):
                    pointerLocation = location
                case .ended:
                    pointerLocation = nil
                }
            }
            .onDrop(of: [UTType.fileURL], isTargeted: $isDropTargeted) { providers in
                handleDrop(providers: providers)
            }
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear { onPreferredSizeChange(geo.size) }
                        .onChange(of: geo.size) { newSize in
                            onPreferredSizeChange(newSize)
                        }
                }
            )
            .onChange(of: openFolderID) { newValue in
                state.isPopoverPresented = (newValue != nil) || isFileTrayOpen
            }
            .onChange(of: isFileTrayOpen) { newValue in
                state.isPopoverPresented = (openFolderID != nil) || newValue
            }
    }

    @ViewBuilder
    private var dockLayout: some View {
        let spacing: CGFloat = 8
        if edge.isHorizontal {
            HStack(alignment: .bottom, spacing: spacing) {
                dockContents
            }
        } else {
            VStack(alignment: edge == .left ? .leading : .trailing, spacing: spacing) {
                dockContents
            }
        }
    }

    @ViewBuilder
    private var dockContents: some View {
        if widgetPlacement == .leading, !state.effectiveEnabledWidgets.isEmpty || !Defaults[.proDockProfiles].isEmpty {
            ProDockWidgetStrip(
                state: state,
                service: state.widgetService,
                edge: edge,
                iconSize: iconSize
            )
            dockDivider
        }

        ForEach(state.appEntries) { entry in
            let itemId = "app.\(entry.bundleIdentifier)"
            ProDockIconButton(
                title: entry.appName,
                icon: iconForApp(entry),
                baseSize: iconSize,
                scale: scaleForItem(id: itemId),
                edge: edge,
                showRunningDot: showRunningIndicator && entry.isRunning,
                isActive: entry.isActive,
                isHidden: entry.isHidden,
                badgeCount: nil,
                onTap: { state.handleAppClick(entry) },
                onHoverChanged: { hovering, globalFrame in
                    let screenFrame = convertGlobalFrameToScreen(globalFrame)
                    state.handleAppHoverChanged(
                        isHovering: hovering,
                        entry: entry,
                        itemFrameInScreen: screenFrame,
                        edge: edge,
                        screen: screen
                    )
                }
            )
            .background(centerTracker(id: itemId))
            .contextMenu { appContextMenu(for: entry) }
        }

        if !state.pinnedFolders.isEmpty || showFileTray || showTrash {
            dockDivider
        }

        ForEach(state.pinnedFolders) { folder in
            let itemId = "folder.\(folder.id.uuidString)"
            ProDockIconButton(
                title: folder.name,
                icon: NSWorkspace.shared.icon(forFile: folder.path),
                baseSize: iconSize,
                scale: scaleForItem(id: itemId),
                edge: edge,
                showRunningDot: false,
                isActive: false,
                isHidden: false,
                badgeCount: nil,
                onTap: {
                    openFolderID = (openFolderID == folder.id) ? nil : folder.id
                },
                onHoverChanged: { _, _ in }
            )
            .background(centerTracker(id: itemId))
            .popover(isPresented: Binding(
                get: { openFolderID == folder.id },
                set: { if !$0 { openFolderID = nil } }
            )) {
                ProDockFolderPopover(folder: folder) {
                    openFolderID = nil
                }
            }
            .contextMenu {
                Button(String(localized: "Open in Finder")) {
                    NSWorkspace.shared.open(URL(fileURLWithPath: folder.path))
                }
                Button(String(localized: "Remove from Dock"), role: .destructive) {
                    state.removePinnedFolder(id: folder.id)
                }
            }
        }

        if showFileTray {
            let itemId = "system.fileTray"
            let trayIcon = NSImage(systemSymbolName: "tray.full.fill", accessibilityDescription: "File Tray")
                ?? NSWorkspace.shared.icon(forFileType: "public.folder")
            ProDockIconButton(
                title: String(localized: "File Tray"),
                icon: trayIcon,
                baseSize: iconSize,
                scale: scaleForItem(id: itemId),
                edge: edge,
                showRunningDot: false,
                isActive: false,
                isHidden: false,
                badgeCount: state.fileTrayItems.isEmpty ? nil : state.fileTrayItems.count,
                onTap: { isFileTrayOpen.toggle() },
                onHoverChanged: { _, _ in }
            )
            .background(centerTracker(id: itemId))
            .popover(isPresented: $isFileTrayOpen) {
                ProDockFileTrayPopover(state: state) {
                    isFileTrayOpen = false
                }
            }
            .contextMenu {
                if !state.fileTrayItems.isEmpty {
                    Button(String(localized: "Clear File Tray"), role: .destructive) {
                        state.clearFileTray()
                    }
                }
            }
        }

        if showTrash {
            let itemId = "system.trash"
            ProDockIconButton(
                title: String(localized: "Trash"),
                icon: trashIcon(),
                baseSize: iconSize,
                scale: scaleForItem(id: itemId),
                edge: edge,
                showRunningDot: false,
                isActive: false,
                isHidden: false,
                badgeCount: nil,
                onTap: { state.openTrash() },
                onHoverChanged: { _, _ in }
            )
            .background(centerTracker(id: itemId))
            .contextMenu {
                Button(String(localized: "Open Trash")) {
                    state.openTrash()
                }
                if state.trashHasItems {
                    Button(String(localized: "Empty Trash…"), role: .destructive) {
                        state.emptyTrash()
                    }
                }
            }
        }

        if widgetPlacement == .trailing, !state.effectiveEnabledWidgets.isEmpty || !Defaults[.proDockProfiles].isEmpty {
            dockDivider
            ProDockWidgetStrip(
                state: state,
                service: state.widgetService,
                edge: edge,
                iconSize: iconSize
            )
        }
    }

    @ViewBuilder
    private var dockDivider: some View {
        if edge.isHorizontal {
            RoundedRectangle(cornerRadius: 1)
                .fill(Color.primary.opacity(0.22))
                .frame(width: 1.5, height: max(28, iconSize * 0.65))
                .padding(.horizontal, 4)
        } else {
            RoundedRectangle(cornerRadius: 1)
                .fill(Color.primary.opacity(0.22))
                .frame(width: max(28, iconSize * 0.65), height: 1.5)
                .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private var dockBackground: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(macOS 26.0, *) {
            shape
                .fill(.ultraThinMaterial)
                .glassEffect(in: shape)
                .shadow(color: .black.opacity(0.22), radius: 16, y: 6)
        } else {
            shape
                .fill(.ultraThinMaterial)
                .overlay(shape.stroke(Color.primary.opacity(0.16), lineWidth: 0.75))
                .shadow(color: .black.opacity(0.22), radius: 16, y: 6)
        }
    }

    @ViewBuilder
    private func appContextMenu(for entry: ProDockAppEntry) -> some View {
        Button(entry.isRunning ? String(localized: "Show") : String(localized: "Open")) {
            state.handleAppClick(entry)
        }
        if entry.isPinned {
            Button(String(localized: "Remove from Dock")) {
                state.unpinApp(bundleIdentifier: entry.bundleIdentifier)
            }
        } else {
            Button(String(localized: "Keep in Dock")) {
                state.pinApp(entry)
            }
        }
        if entry.appURL != nil {
            Button(String(localized: "Show in Finder")) {
                state.showInFinder(url: entry.appURL)
            }
        }
        if entry.isRunning {
            Divider()
            Button(String(localized: "Quit")) {
                state.quitApp(entry, force: false)
            }
            Button(String(localized: "Force Quit"), role: .destructive) {
                state.quitApp(entry, force: true)
            }
        }
    }

    private func centerTracker(id: String) -> some View {
        GeometryReader { geo in
            let frame = geo.frame(in: .named(dockSpaceName))
            let center = edge.isHorizontal ? frame.midX : frame.midY
            Color.clear.preference(key: ProDockItemCenterPreferenceKey.self, value: [id: center])
        }
    }

    private func scaleForItem(id: String) -> CGFloat {
        guard magnificationEnabled,
              let pointerLocation,
              let itemCenter = itemCenters[id]
        else { return 1.0 }

        let pointerAxis = edge.isHorizontal ? pointerLocation.x : pointerLocation.y
        let distance = abs(itemCenter - pointerAxis)
        let radius = iconSize * 2.6
        guard distance < radius else { return 1.0 }

        let normalized = cos((distance / radius) * (.pi / 2))
        let maxScale = max(1.0, magnificationScale)
        return 1.0 + (maxScale - 1.0) * (normalized * normalized)
    }

    private func iconForApp(_ entry: ProDockAppEntry) -> NSImage {
        if let runningIcon = entry.runningApplication?.icon {
            return runningIcon
        }
        if let path = entry.appURL?.path {
            return NSWorkspace.shared.icon(forFile: path)
        }
        return NSImage(systemSymbolName: "app.dashed", accessibilityDescription: entry.appName) ?? NSImage()
    }

    private func trashIcon() -> NSImage {
        let code = state.trashHasItems ? OSType(kFullTrashIcon) : OSType(kTrashIcon)
        return NSWorkspace.shared.icon(forFileType: NSFileTypeForHFSTypeCode(code))
    }

    private func convertGlobalFrameToScreen(_ globalFrame: CGRect) -> CGRect {
        guard let window = NSApp.windows.first(where: { panel in
            (panel as? ProDockPanel)?.targetScreen.uniqueIdentifier() == screen.uniqueIdentifier()
        }) else {
            return globalFrame
        }
        let windowFrame = window.frame
        let screenX = windowFrame.minX + globalFrame.minX
        let screenY = windowFrame.maxY - globalFrame.maxY
        return CGRect(x: screenX, y: screenY, width: globalFrame.width, height: globalFrame.height)
    }

    private func handleDrop(providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers where provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
            handled = true
            provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
                let url: URL? = if let data = item as? Data {
                    URL(dataRepresentation: data, relativeTo: nil)
                } else if let directURL = item as? URL {
                    directURL
                } else {
                    nil
                }
                guard let url else { return }
                Task { @MainActor in
                    state.addFileTrayURL(url)
                }
            }
        }
        return handled
    }
}

private struct ProDockFolderPopover: View {
    let folder: ProDockPinnedFolder
    let onDismiss: () -> Void

    @State private var items: [URL] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(folder.name)
                    .font(.headline)
                Spacer()
                Button(String(localized: "Open in Finder")) {
                    NSWorkspace.shared.open(URL(fileURLWithPath: folder.path))
                    onDismiss()
                }
                .buttonStyle(.link)
            }

            Divider()

            if items.isEmpty {
                Text(String(localized: "Folder is empty"))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 20)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(items, id: \.path) { url in
                            Button {
                                NSWorkspace.shared.open(url)
                                onDismiss()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                                        .resizable()
                                        .frame(width: 20, height: 20)
                                    Text(url.lastPathComponent)
                                        .lineLimit(1)
                                    Spacer()
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxHeight: 280)
            }
        }
        .padding(12)
        .frame(width: 280)
        .onAppear { loadItems() }
    }

    private func loadItems() {
        let folderURL = URL(fileURLWithPath: folder.path)
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: folderURL,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        )) ?? []
        items = contents.sorted {
            $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending
        }
    }
}

private struct ProDockFileTrayPopover: View {
    @ObservedObject var state: ProDockState
    let onDismiss: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(String(localized: "File Tray"))
                    .font(.headline)
                Spacer()
                if !state.fileTrayItems.isEmpty {
                    Button(String(localized: "Clear All"), role: .destructive) {
                        state.clearFileTray()
                    }
                    .buttonStyle(.link)
                }
            }

            Divider()

            if state.fileTrayItems.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "tray.and.arrow.down")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text(String(localized: "Drop files onto the Dock to keep them handy across restarts."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(state.fileTrayItems) { item in
                            HStack(spacing: 8) {
                                Button {
                                    NSWorkspace.shared.open(URL(fileURLWithPath: item.path))
                                    onDismiss()
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(nsImage: NSWorkspace.shared.icon(forFile: item.path))
                                            .resizable()
                                            .frame(width: 22, height: 22)
                                        Text(item.name)
                                            .lineLimit(1)
                                        Spacer()
                                    }
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)

                                Button {
                                    NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: item.path)])
                                } label: {
                                    Image(systemName: "folder")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help(String(localized: "Show in Finder"))

                                Button {
                                    state.removeFileTrayItem(id: item.id)
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help(String(localized: "Remove"))
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                        }
                    }
                }
                .frame(maxHeight: 280)
            }
        }
        .padding(12)
        .frame(width: 300)
    }
}

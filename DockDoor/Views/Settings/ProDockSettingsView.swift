import AppKit
import Defaults
import SwiftUI
import UniformTypeIdentifiers

struct ProDockSettingsView: View {
    @Default(.enableProDock) private var enableProDock
    @Default(.proDockDisplayMode) private var displayMode
    @Default(.proDockEdge) private var edge
    @Default(.proDockDisplayConfigs) private var displayConfigs
    @Default(.proDockIconSize) private var iconSize
    @Default(.proDockMagnificationEnabled) private var magnificationEnabled
    @Default(.proDockMagnificationScale) private var magnificationScale
    @Default(.proDockAutoHide) private var autoHide
    @Default(.proDockAutoHideDelay) private var autoHideDelay
    @Default(.proDockShowRunningIndicator) private var showRunningIndicator
    @Default(.proDockShowUnpinnedRunningApps) private var showUnpinnedRunningApps
    @Default(.proDockShowTrash) private var showTrash
    @Default(.proDockShowFileTray) private var showFileTray
    @Default(.proDockCornerRadius) private var cornerRadius
    @Default(.proDockPinnedApps) private var pinnedApps
    @Default(.proDockPinnedFolders) private var pinnedFolders
    @Default(.proDockFileTrayItems) private var fileTrayItems
    @Default(.proDockProfiles) private var profiles
    @Default(.proDockActiveProfileID) private var activeProfileID
    @Default(.proDockAppSenseEnabled) private var appSenseEnabled
    @Default(.proDockWidgetPlacement) private var widgetPlacement
    @Default(.proDockEnabledWidgets) private var enabledWidgets
    @Default(.proDockShowPreviewProcessStats) private var showPreviewProcessStats

    @State private var newProfileName = ""

    var body: some View {
        SettingsFormView {
            enableSection
            if enableProDock {
                displaysAndPositionSection
                appearanceAndMagnificationSection
                behaviorSection
                widgetsSection
                profilesAndAppSenseSection
                pinnedItemsSection
            }
            previewEnhancementsSection
        }
    }

    private var enableSection: some View {
        SettingsSection("Pro Custom Dock") {
            Toggle(isOn: $enableProDock) {
                Text("Enable Custom Pro Dock")
            }
            .settingsAnnotation("Displays a customizable multi-display Dock with ProMotion magnification, pinned folders, and a persistent file tray.")
            .settingsSearchTarget("proDock.enable")
        }
    }

    private var displaysAndPositionSection: some View {
        SettingsSection("Displays & Position") {
            Picker("Display Mode", selection: $displayMode) {
                ForEach(ProDockDisplayMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .settingsSearchTarget("proDock.displayMode")

            if displayMode != .customPerDisplay {
                Picker("Screen Edge", selection: $edge) {
                    ForEach(ProDockEdge.allCases) { edgeOption in
                        Text(edgeOption.displayName).tag(edgeOption)
                    }
                }
                .settingsSearchTarget("proDock.edge")
            } else {
                ForEach(NSScreen.screens, id: \.self) { screen in
                    let screenId = screen.uniqueIdentifier()
                    let binding = displayConfigBinding(for: screenId, isPrimary: screen == NSScreen.screens.first)
                    HStack {
                        Toggle(isOn: Binding(
                            get: { binding.wrappedValue.enabled },
                            set: { binding.wrappedValue.enabled = $0 }
                        )) {
                            Text(screen.localizedName)
                        }
                        Spacer()
                        Picker("", selection: Binding(
                            get: { binding.wrappedValue.edge },
                            set: { binding.wrappedValue.edge = $0 }
                        )) {
                            ForEach(ProDockEdge.allCases) { edgeOption in
                                Text(edgeOption.displayName).tag(edgeOption)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 110)
                        .disabled(!binding.wrappedValue.enabled)
                    }
                }
            }
        }
    }

    private var appearanceAndMagnificationSection: some View {
        SettingsSection("Appearance & Magnification") {
            SettingsSliderRow(
                title: "Icon Size",
                value: $iconSize,
                range: 32 ... 96,
                defaultValue: 52,
                unit: " pt",
                step: 2
            )
            .settingsSearchTarget("proDock.iconSize")

            Toggle(isOn: $magnificationEnabled) {
                Text("Enable Magnification")
            }
            .settingsSearchTarget("proDock.magnification")

            if magnificationEnabled {
                SettingsSliderRow(
                    title: "Magnification Scale",
                    value: $magnificationScale,
                    range: 1.1 ... 2.2,
                    defaultValue: 1.55,
                    unit: "×",
                    step: 0.05,
                    decimals: 2
                )
                .settingsSearchTarget("proDock.magnificationScale")
            }

            SettingsSliderRow(
                title: "Corner Radius",
                value: $cornerRadius,
                range: 8 ... 34,
                defaultValue: 22,
                unit: " pt",
                step: 1
            )
            .settingsSearchTarget("proDock.cornerRadius")
        }
    }

    private var behaviorSection: some View {
        SettingsSection("Behavior") {
            Toggle(isOn: $autoHide) {
                Text("Automatically hide and show the Pro Dock")
            }
            .settingsSearchTarget("proDock.autoHide")

            if autoHide {
                SettingsSliderRow(
                    title: "Auto-hide Delay",
                    value: $autoHideDelay,
                    range: 0.1 ... 1.5,
                    defaultValue: 0.45,
                    unit: " s",
                    step: 0.05,
                    decimals: 2
                )
                .settingsSearchTarget("proDock.autoHideDelay")
            }

            Toggle(isOn: $showRunningIndicator) {
                Text("Show running app indicators")
            }
            .settingsSearchTarget("proDock.runningIndicator")

            Toggle(isOn: $showUnpinnedRunningApps) {
                Text("Show unpinned running apps")
            }
            .settingsSearchTarget("proDock.unpinnedRunning")

            Toggle(isOn: $showFileTray) {
                Text("Show persistent File Tray")
            }
            .settingsSearchTarget("proDock.fileTray")

            Toggle(isOn: $showTrash) {
                Text("Show Trash in Pro Dock")
            }
            .settingsSearchTarget("proDock.showTrash")
        }
    }

    private var widgetsSection: some View {
        SettingsSection("Dock Widgets") {
            Picker("Widget Placement", selection: $widgetPlacement) {
                ForEach(ProDockWidgetPlacement.allCases) { placement in
                    Text(placement.displayName).tag(placement)
                }
            }
            .settingsSearchTarget("proDock.widgetPlacement")

            ForEach(ProDockWidgetKind.allCases) { kind in
                Toggle(isOn: Binding(
                    get: { enabledWidgets.contains(kind) },
                    set: { isOn in
                        if isOn {
                            if !enabledWidgets.contains(kind) {
                                enabledWidgets.append(kind)
                            }
                        } else {
                            enabledWidgets.removeAll { $0 == kind }
                        }
                    }
                )) {
                    Label(kind.displayName, systemImage: kind.systemImage)
                }
            }
        }
    }

    private var profilesAndAppSenseSection: some View {
        SettingsSection("Profiles & AppSense") {
            Toggle(isOn: $appSenseEnabled) {
                Text("Enable AppSense automatic profile switching")
            }
            .settingsAnnotation("Automatically switches your Dock profile when a matching trigger app becomes active.")
            .settingsSearchTarget("proDock.appSense")

            Picker("Active Profile", selection: $activeProfileID) {
                Text("Default Dock").tag(UUID?.none)
                ForEach(profiles) { profile in
                    Text(profile.name).tag(UUID?.some(profile.id))
                }
            }
            .settingsSearchTarget("proDock.activeProfile")

            HStack {
                TextField("New profile name (e.g. Coding, Design)", text: $newProfileName)
                Button("Create from Current") {
                    let trimmed = newProfileName.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    let profile = ProDockProfile(
                        name: trimmed,
                        pinnedApps: pinnedApps,
                        pinnedFolders: pinnedFolders,
                        enabledWidgets: enabledWidgets
                    )
                    profiles.append(profile)
                    activeProfileID = profile.id
                    newProfileName = ""
                }
                .buttonStyle(.settings)
                .disabled(newProfileName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }

            if !profiles.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach($profiles) { $profile in
                        HStack {
                            Image(systemName: profile.icon)
                                .foregroundStyle(.secondary)
                            Text(profile.name)
                                .fontWeight(activeProfileID == profile.id ? .semibold : .regular)
                            Spacer()
                            Button("Add Trigger App…") {
                                addTriggerApp(to: $profile)
                            }
                            .buttonStyle(.settings)
                            Button {
                                if activeProfileID == profile.id {
                                    activeProfileID = nil
                                }
                                profiles.removeAll { $0.id == profile.id }
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                        if !profile.triggerBundleIdentifiers.isEmpty {
                            Text("Triggers: \(profile.triggerBundleIdentifiers.joined(separator: ", "))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    private var previewEnhancementsSection: some View {
        SettingsSection("Window Preview Enhancements") {
            Toggle(isOn: $showPreviewProcessStats) {
                Text("Show live CPU & memory usage in preview header")
            }
            .settingsAnnotation("Displays real-time CPU percentage and resident memory next to the app name when hovering Dock previews.")
            .settingsSearchTarget("proDock.previewProcessStats")
        }
    }

    private var pinnedItemsSection: some View {
        SettingsSection("Pinned Apps, Folders & File Tray") {
            LabeledContent("Native macOS Dock") {
                Button("Import Apps & Folders from macOS Dock") {
                    let imported = ProDockPlistImporter.importFromNativeDock()
                    if !imported.apps.isEmpty {
                        pinnedApps = imported.apps
                    }
                    if !imported.folders.isEmpty {
                        pinnedFolders = imported.folders
                    }
                }
                .buttonStyle(.settings)
                .settingsSearchTarget("proDock.importNativeDock")
            }

            LabeledContent("Pinned Apps (\(pinnedApps.count))") {
                Button("Add App…") { pickApp() }
                    .buttonStyle(.settings)
            }

            if !pinnedApps.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(pinnedApps) { app in
                        HStack(spacing: 8) {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: app.appPath))
                                .resizable()
                                .frame(width: 20, height: 20)
                            Text(app.appName)
                                .lineLimit(1)
                            Spacer()
                            Button {
                                pinnedApps.removeAll { $0.bundleIdentifier == app.bundleIdentifier }
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            LabeledContent("Pinned Folders (\(pinnedFolders.count))") {
                Button("Add Folder…") { pickFolder() }
                    .buttonStyle(.settings)
            }

            if !pinnedFolders.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(pinnedFolders) { folder in
                        HStack(spacing: 8) {
                            Image(nsImage: NSWorkspace.shared.icon(forFile: folder.path))
                                .resizable()
                                .frame(width: 20, height: 20)
                            Text(folder.name)
                                .lineLimit(1)
                            Spacer()
                            Button {
                                pinnedFolders.removeAll { $0.id == folder.id }
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            if showFileTray {
                LabeledContent("File Tray Items (\(fileTrayItems.count))") {
                    Button("Clear File Tray", role: .destructive) {
                        fileTrayItems = []
                    }
                    .buttonStyle(.settings)
                    .disabled(fileTrayItems.isEmpty)
                }
            }
        }
    }

    private func displayConfigBinding(for screenId: String, isPrimary: Bool) -> Binding<ProDockDisplayConfig> {
        Binding {
            displayConfigs.first(where: { $0.screenIdentifier == screenId })
                ?? ProDockDisplayConfig(screenIdentifier: screenId, enabled: isPrimary, edge: edge)
        } set: { newValue in
            if let idx = displayConfigs.firstIndex(where: { $0.screenIdentifier == screenId }) {
                displayConfigs[idx] = newValue
            } else {
                displayConfigs.append(newValue)
            }
        }
    }

    private func pickApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url,
              let bundle = Bundle(url: url),
              let bundleId = bundle.bundleIdentifier
        else { return }

        guard !pinnedApps.contains(where: { $0.bundleIdentifier == bundleId }) else { return }
        let name = FileManager.default.displayName(atPath: url.path)
        pinnedApps.append(ProDockPinnedApp(bundleIdentifier: bundleId, appName: name, appPath: url.path))
    }

    private func pickFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        guard !pinnedFolders.contains(where: { $0.path == url.path }) else { return }
        let name = FileManager.default.displayName(atPath: url.path)
        pinnedFolders.append(ProDockPinnedFolder(path: url.path, name: name))
    }

    private func addTriggerApp(to profile: Binding<ProDockProfile>) {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        guard panel.runModal() == .OK, let url = panel.url,
              let bundle = Bundle(url: url),
              let bundleId = bundle.bundleIdentifier
        else { return }

        if !profile.wrappedValue.triggerBundleIdentifiers.contains(bundleId) {
            profile.wrappedValue.triggerBundleIdentifiers.append(bundleId)
        }
    }
}

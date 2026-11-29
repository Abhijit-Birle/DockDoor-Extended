import AppKit
import Combine
import Defaults
import Foundation

@MainActor
final class ProDockState: ObservableObject {
    @Published private(set) var appEntries: [ProDockAppEntry] = []
    @Published private(set) var pinnedFolders: [ProDockPinnedFolder] = []
    @Published private(set) var fileTrayItems: [ProDockFileTrayItem] = []
    @Published private(set) var trashHasItems: Bool = false
    @Published private(set) var activeProfile: ProDockProfile?
    @Published var isPopoverPresented: Bool = false

    let widgetService = ProDockWidgetService()

    private weak var previewCoordinator: SharedPreviewWindowCoordinator?
    private var cancellables = Set<AnyCancellable>()
    private var hoverHideTask: Task<Void, Never>?
    private var currentlyHoveredBundleId: String?

    init(previewCoordinator: SharedPreviewWindowCoordinator?) {
        self.previewCoordinator = previewCoordinator
        seedFromNativeDockIfNeeded()
        setupObservers()
        refreshApps()
        refreshFoldersAndTray()
        refreshTrashState()
    }

    private func seedFromNativeDockIfNeeded() {
        if Defaults[.proDockPinnedApps].isEmpty, Defaults[.proDockPinnedFolders].isEmpty {
            let imported = ProDockPlistImporter.importFromNativeDock()
            if !imported.apps.isEmpty {
                Defaults[.proDockPinnedApps] = imported.apps
            }
            if !imported.folders.isEmpty {
                Defaults[.proDockPinnedFolders] = imported.folders
            }
        }
    }

    private func setupObservers() {
        let wsCenter = NSWorkspace.shared.notificationCenter
        let notifications: [Notification.Name] = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
            NSWorkspace.didHideApplicationNotification,
            NSWorkspace.didUnhideApplicationNotification,
        ]
        for name in notifications {
            wsCenter.publisher(for: name)
                .receive(on: RunLoop.main)
                .sink { [weak self] notification in
                    if name == NSWorkspace.didActivateApplicationNotification,
                       let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                    {
                        self?.handleAppSenseActivation(app)
                    }
                    self?.refreshApps()
                    self?.refreshTrashState()
                }
                .store(in: &cancellables)
        }

        Defaults.publisher(.proDockProfiles)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshActiveProfile()
                self?.refreshApps()
                self?.refreshFoldersAndTray()
            }
            .store(in: &cancellables)

        Defaults.publisher(.proDockActiveProfileID)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.refreshActiveProfile()
                self?.refreshApps()
                self?.refreshFoldersAndTray()
            }
            .store(in: &cancellables)

        Defaults.publisher(.proDockPinnedApps)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshApps() }
            .store(in: &cancellables)

        Defaults.publisher(.proDockShowUnpinnedRunningApps)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshApps() }
            .store(in: &cancellables)

        Defaults.publisher(.proDockPinnedFolders)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshFoldersAndTray() }
            .store(in: &cancellables)

        Defaults.publisher(.proDockFileTrayItems)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshFoldersAndTray() }
            .store(in: &cancellables)
    }

    private func handleAppSenseActivation(_ app: NSRunningApplication) {
        guard Defaults[.proDockAppSenseEnabled],
              let bundleId = app.bundleIdentifier
        else { return }
        let profiles = Defaults[.proDockProfiles]
        if let matched = profiles.first(where: { $0.triggerBundleIdentifiers.contains(bundleId) }),
           Defaults[.proDockActiveProfileID] != matched.id
        {
            Defaults[.proDockActiveProfileID] = matched.id
        }
    }

    func refreshActiveProfile() {
        let activeId = Defaults[.proDockActiveProfileID]
        activeProfile = Defaults[.proDockProfiles].first(where: { $0.id == activeId })
    }

    func switchToProfile(_ id: UUID?) {
        Defaults[.proDockActiveProfileID] = id
    }

    var effectiveEnabledWidgets: [ProDockWidgetKind] {
        activeProfile?.enabledWidgets ?? Defaults[.proDockEnabledWidgets]
    }

    func refreshApps() {
        refreshActiveProfile()
        let pinned = activeProfile?.pinnedApps ?? Defaults[.proDockPinnedApps]
        let showUnpinned = Defaults[.proDockShowUnpinnedRunningApps]
        let ownBundleId = Bundle.main.bundleIdentifier

        let running = NSWorkspace.shared.runningApplications.filter { app in
            app.activationPolicy == .regular && app.bundleIdentifier != ownBundleId
        }

        var runningByBundleId: [String: NSRunningApplication] = [:]
        for app in running {
            if let bundleId = app.bundleIdentifier, runningByBundleId[bundleId] == nil {
                runningByBundleId[bundleId] = app
            }
        }

        var entries: [ProDockAppEntry] = []
        var seenBundleIds = Set<String>()

        for pinnedApp in pinned {
            seenBundleIds.insert(pinnedApp.bundleIdentifier)
            let runningApp = runningByBundleId[pinnedApp.bundleIdentifier]
            entries.append(ProDockAppEntry(
                bundleIdentifier: pinnedApp.bundleIdentifier,
                appName: pinnedApp.appName,
                appURL: runningApp?.bundleURL ?? URL(fileURLWithPath: pinnedApp.appPath),
                isPinned: true,
                isRunning: runningApp != nil,
                isActive: runningApp?.isActive ?? false,
                isHidden: runningApp?.isHidden ?? false,
                runningApplication: runningApp
            ))
        }

        if showUnpinned {
            for app in running {
                guard let bundleId = app.bundleIdentifier, !seenBundleIds.contains(bundleId) else { continue }
                seenBundleIds.insert(bundleId)
                entries.append(ProDockAppEntry(
                    bundleIdentifier: bundleId,
                    appName: app.localizedName ?? bundleId,
                    appURL: app.bundleURL,
                    isPinned: false,
                    isRunning: true,
                    isActive: app.isActive,
                    isHidden: app.isHidden,
                    runningApplication: app
                ))
            }
        }

        appEntries = entries
    }

    func refreshFoldersAndTray() {
        pinnedFolders = activeProfile?.pinnedFolders ?? Defaults[.proDockPinnedFolders]
        fileTrayItems = Defaults[.proDockFileTrayItems].filter {
            FileManager.default.fileExists(atPath: $0.path)
        }
    }

    func refreshTrashState() {
        let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        let contents = (try? FileManager.default.contentsOfDirectory(atPath: trashURL.path)) ?? []
        trashHasItems = !contents.filter { !$0.hasPrefix(".") }.isEmpty
    }

    // MARK: - App Actions

    func handleAppClick(_ entry: ProDockAppEntry) {
        if let app = entry.runningApplication {
            if app.isActive, !app.isHidden {
                app.hide()
            } else {
                if app.isHidden { app.unhide() }
                app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
            }
        } else if let url = entry.appURL {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = true
            NSWorkspace.shared.openApplication(at: url, configuration: config)
        }
    }

    func pinApp(_ entry: ProDockAppEntry) {
        var pinned = Defaults[.proDockPinnedApps]
        guard !pinned.contains(where: { $0.bundleIdentifier == entry.bundleIdentifier }),
              let path = entry.appURL?.path
        else { return }
        pinned.append(ProDockPinnedApp(
            bundleIdentifier: entry.bundleIdentifier,
            appName: entry.appName,
            appPath: path
        ))
        Defaults[.proDockPinnedApps] = pinned
    }

    func unpinApp(bundleIdentifier: String) {
        Defaults[.proDockPinnedApps].removeAll { $0.bundleIdentifier == bundleIdentifier }
    }

    func quitApp(_ entry: ProDockAppEntry, force: Bool = false) {
        guard let app = entry.runningApplication else { return }
        if force {
            app.forceTerminate()
        } else {
            app.terminate()
        }
    }

    func showInFinder(url: URL?) {
        guard let url else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    // MARK: - Hover Previews

    func handleAppHoverChanged(
        isHovering: Bool,
        entry: ProDockAppEntry,
        itemFrameInScreen: CGRect,
        edge: ProDockEdge,
        screen: NSScreen
    ) {
        if isHovering {
            hoverHideTask?.cancel()
            currentlyHoveredBundleId = entry.bundleIdentifier

            guard entry.isRunning,
                  let runningApp = entry.runningApplication,
                  let previewCoordinator
            else {
                previewCoordinator?.hideWindow()
                return
            }

            Task { [weak self] in
                let windows = await (try? WindowUtil.getActiveWindows(of: runningApp)) ?? []
                await MainActor.run {
                    guard let self,
                          self.currentlyHoveredBundleId == entry.bundleIdentifier,
                          !windows.isEmpty
                    else { return }

                    let mouseCenter = CGPoint(x: itemFrameInScreen.midX, y: itemFrameInScreen.midY)
                    previewCoordinator.showWindow(
                        appName: entry.appName,
                        windows: windows,
                        mouseLocation: mouseCenter,
                        mouseScreen: screen,
                        dockItemElement: nil,
                        bundleIdentifier: entry.bundleIdentifier,
                        bypassDockMouseValidation: true,
                        dockPositionOverride: edge.dockPosition,
                        dockItemFrameOverride: itemFrameInScreen
                    )
                }
            }
        } else {
            if currentlyHoveredBundleId == entry.bundleIdentifier {
                currentlyHoveredBundleId = nil
            }
            hoverHideTask?.cancel()
            hoverHideTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: 220_000_000)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    guard let self,
                          self.currentlyHoveredBundleId == nil,
                          let previewCoordinator = self.previewCoordinator,
                          !previewCoordinator.mouseIsWithinPreviewWindow
                    else { return }
                    previewCoordinator.hideWindow()
                }
            }
        }
    }

    // MARK: - Folders & File Tray

    func addPinnedFolder(url: URL) {
        var folders = Defaults[.proDockPinnedFolders]
        guard !folders.contains(where: { $0.path == url.path }) else { return }
        let name = FileManager.default.displayName(atPath: url.path)
        folders.append(ProDockPinnedFolder(path: url.path, name: name))
        Defaults[.proDockPinnedFolders] = folders
    }

    func removePinnedFolder(id: UUID) {
        Defaults[.proDockPinnedFolders].removeAll { $0.id == id }
    }

    func addFileTrayURL(_ url: URL) {
        var items = Defaults[.proDockFileTrayItems]
        guard !items.contains(where: { $0.path == url.path }) else { return }
        let name = FileManager.default.displayName(atPath: url.path)
        items.insert(ProDockFileTrayItem(path: url.path, name: name), at: 0)
        Defaults[.proDockFileTrayItems] = items
    }

    func removeFileTrayItem(id: UUID) {
        Defaults[.proDockFileTrayItems].removeAll { $0.id == id }
    }

    func clearFileTray() {
        Defaults[.proDockFileTrayItems] = []
    }

    func importFromNativeDock() {
        let imported = ProDockPlistImporter.importFromNativeDock()
        if !imported.apps.isEmpty {
            Defaults[.proDockPinnedApps] = imported.apps
        }
        if !imported.folders.isEmpty {
            Defaults[.proDockPinnedFolders] = imported.folders
        }
    }

    func openTrash() {
        let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        NSWorkspace.shared.open(trashURL)
    }

    func emptyTrash() {
        let script = NSAppleScript(source: "tell application \"Finder\" to empty the trash")
        var errorInfo: NSDictionary?
        script?.executeAndReturnError(&errorInfo)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.refreshTrashState()
        }
    }
}

@MainActor
final class ProDockCoordinator {
    let state: ProDockState
    private weak var previewCoordinator: SharedPreviewWindowCoordinator?
    private var panels: [String: ProDockPanel] = [:]
    private var cancellables = Set<AnyCancellable>()
    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var autoHideTask: Task<Void, Never>?

    init(previewCoordinator: SharedPreviewWindowCoordinator?) {
        self.previewCoordinator = previewCoordinator
        state = ProDockState(previewCoordinator: previewCoordinator)
        setupObservers()
        reconcilePanels()
    }

    deinit {
        if let globalMouseMonitor {
            NSEvent.removeMonitor(globalMouseMonitor)
        }
        if let localMouseMonitor {
            NSEvent.removeMonitor(localMouseMonitor)
        }
    }

    private func setupObservers() {
        NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.reconcilePanels()
            }
            .store(in: &cancellables)

        Defaults.publisher(.enableProDock)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.reconcilePanels() }
            .store(in: &cancellables)

        Defaults.publisher(.proDockDisplayMode)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.reconcilePanels() }
            .store(in: &cancellables)

        Defaults.publisher(.proDockEdge)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.reconcilePanels() }
            .store(in: &cancellables)

        Defaults.publisher(.proDockDisplayConfigs)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.reconcilePanels() }
            .store(in: &cancellables)

        Defaults.publisher(.proDockAutoHide)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.reconcileAutoHideMonitor()
                self?.reconcilePanels()
            }
            .store(in: &cancellables)

        Defaults.publisher(.proDockIconSize)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.repositionAllPanels() }
            .store(in: &cancellables)
    }

    func reconcilePanels() {
        guard Defaults[.enableProDock] else {
            for panel in panels.values {
                panel.orderOut(nil)
            }
            panels.removeAll()
            reconcileAutoHideMonitor()
            return
        }

        let mode = Defaults[.proDockDisplayMode]
        let defaultEdge = Defaults[.proDockEdge]
        let configs = Defaults[.proDockDisplayConfigs]
        let primaryScreenId = NSScreen.screens.first?.uniqueIdentifier()

        var activeScreenIds = Set<String>()

        for screen in NSScreen.screens {
            let screenId = screen.uniqueIdentifier()
            let shouldShow: Bool
            let edge: ProDockEdge

            switch mode {
            case .allDisplays:
                shouldShow = true
                edge = defaultEdge
            case .primaryOnly:
                shouldShow = (screenId == primaryScreenId)
                edge = defaultEdge
            case .customPerDisplay:
                if let cfg = configs.first(where: { $0.screenIdentifier == screenId }) {
                    shouldShow = cfg.enabled
                    edge = cfg.edge
                } else {
                    shouldShow = (screenId == primaryScreenId)
                    edge = defaultEdge
                }
            }

            if shouldShow {
                activeScreenIds.insert(screenId)
                if let existing = panels[screenId] {
                    existing.updateConfiguration(screen: screen, edge: edge)
                    existing.orderFrontRegardless()
                } else {
                    let panel = ProDockPanel(state: state, screen: screen, edge: edge)
                    panels[screenId] = panel
                    panel.orderFrontRegardless()
                }
            }
        }

        for (screenId, panel) in panels where !activeScreenIds.contains(screenId) {
            panel.orderOut(nil)
            panels.removeValue(forKey: screenId)
        }

        reconcileAutoHideMonitor()
    }

    private func repositionAllPanels() {
        for (screenId, panel) in panels {
            if let screen = NSScreen.screens.first(where: { $0.uniqueIdentifier() == screenId }) {
                panel.updateFrame(for: screen)
            }
        }
    }

    private func reconcileAutoHideMonitor() {
        if let globalMouseMonitor {
            NSEvent.removeMonitor(globalMouseMonitor)
            self.globalMouseMonitor = nil
        }
        if let localMouseMonitor {
            NSEvent.removeMonitor(localMouseMonitor)
            self.localMouseMonitor = nil
        }

        guard Defaults[.enableProDock], Defaults[.proDockAutoHide] else {
            for panel in panels.values {
                panel.setAutoHidden(false)
            }
            return
        }

        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            Task { @MainActor in
                self?.handleMouseMovedForAutoHide()
            }
        }
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            Task { @MainActor in
                self?.handleMouseMovedForAutoHide()
            }
            return event
        }
    }

    private func handleMouseMovedForAutoHide() {
        guard Defaults[.enableProDock], Defaults[.proDockAutoHide] else { return }
        let mouseLoc = NSEvent.mouseLocation

        var hoveredPanel: ProDockPanel?
        for panel in panels.values {
            if panel.isMouseNearTriggerOrInside(mouseLoc) {
                hoveredPanel = panel
                panel.setAutoHidden(false)
            }
        }

        if hoveredPanel == nil, !state.isPopoverPresented, !(previewCoordinator?.mouseIsWithinPreviewWindow ?? false) {
            autoHideTask?.cancel()
            let delayNs = UInt64(max(0.1, Defaults[.proDockAutoHideDelay]) * 1_000_000_000)
            autoHideTask = Task { [weak self] in
                try? await Task.sleep(nanoseconds: delayNs)
                guard !Task.isCancelled else { return }
                await MainActor.run {
                    guard let self,
                          Defaults[.proDockAutoHide],
                          !self.state.isPopoverPresented,
                          !(self.previewCoordinator?.mouseIsWithinPreviewWindow ?? false)
                    else { return }
                    let currentLoc = NSEvent.mouseLocation
                    for panel in self.panels.values where !panel.isMouseNearTriggerOrInside(currentLoc) {
                        panel.setAutoHidden(true)
                    }
                }
            }
        } else {
            autoHideTask?.cancel()
        }
    }
}

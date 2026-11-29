<a id="readme-top"></a>

<div align="center">

<img src="Assets/Assets.xcassets/AppIcon.appiconset/AppIcon-iOS-Default-512x512@1x.png" alt="DockDoor Extended Logo" width="128"/>

</div>

<h1 align="center">DockDoor Extended</h1>

<div align="center">

![Swift](https://img.shields.io/badge/Swift-5.10-FA7343?style=for-the-badge&logo=swift&logoColor=white)
![Xcode](https://img.shields.io/badge/Xcode-27%2B-007ACC?style=for-the-badge&logo=Xcode&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-13%2B-000000?style=for-the-badge&logo=apple&logoColor=white)
![License](https://img.shields.io/badge/License-GPL--3.0-blue?style=for-the-badge)

**Custom multi-display macOS Dock extension with live window previews, interactive widgets, AppSense profiles, and a persistent file tray.**

> **Notice:** `DockDoor-Extended` is an independent, open-source GPL-3.0 fork of [ejbills/DockDoor](https://github.com/ejbills/DockDoor). It is **not** affiliated with, endorsed by, or derived from the official closed-source [DockDoor Pro](https://pro.dockdoor.net) app.

</div>

<br/>

![DockDoor Extended Custom Dock and Live Window Previews](resources/pro/scene-previews.webp)

---

## Table of Contents

1. [Extended Features](#extended-features)
   - [Custom Multi-Display Dock](#custom-multi-display-dock)
   - [Pinned Folders, File Tray & Trash](#pinned-folders-file-tray--trash)
   - [Built-in Interactive Dock Widgets](#built-in-interactive-dock-widgets)
   - [AppSense & Custom Profiles](#appsense--custom-profiles)
   - [Window Preview Process Stats](#window-preview-process-stats)
2. [Core DockDoor Features](#core-dockdoor-features)
   - [Live Window Previews](#live-window-previews)
   - [Alt+Tab Window Switcher](#alttab-window-switcher)
   - [Command-Tab Overlay](#command-tab-overlay)
   - [Folder Pop, Music Controls & Gestures](#folder-pop-music-controls--gestures)
3. [Build & Install](#build--install)
4. [Permissions & Privacy](#permissions--privacy)
5. [License](#license)

---

## Extended Features

### Custom Multi-Display Dock

![DockDoor Extended Spring Magnification](resources/web/pro-magnify-poster.webp)

- **Multi-Display & Per-Display Edge Control:** Run the Custom Dock on **All Displays**, **Primary Display Only**, or configure **Custom per Display** with independent **Bottom**, **Left**, or **Right** screen-edge placement (`ProDockCoordinator`, `ProDockPanel`).
- **Smooth Magnification & Styling:** Adjustable icon size (`32–96 pt`), cosine-curve hover magnification (`1.1×–2.2×`), corner radius, running/active app indicators, and auto-hide with configurable reveal delay (`ProDockView`, `ProDockItemView`).
- **One-Click Native Dock Import:** Automatically imports your pinned apps and folders from `~/Library/Preferences/com.apple.dock.plist` on first launch or anytime from **Settings → Custom Dock**.
- **Live Previews & Context Menus:** Hovering any running app in the Custom Dock triggers DockDoor's live window preview panel. Right-click any icon for **Show / Open**, **Keep in Dock / Remove from Dock**, **Show in Finder**, **Quit**, and **Force Quit**.

### Pinned Folders, File Tray & Trash

- **Pinned Folders:** Pin frequently used folders to your Custom Dock and click them for a scrollable content popover or quick **Open in Finder**.
- **Persistent File Tray:** Drag and drop any file or folder onto the Custom Dock to keep it in the **File Tray** across restarts, with click-to-open, reveal-in-Finder, and individual/bulk removal.
- **Trash Integration:** Live empty/full Trash icon with click-to-open and right-click **Empty Trash…**.

### Built-in Interactive Dock Widgets

Configure up to 8 native widgets at the **Start** or **End** of your Custom Dock (`ProDockWidgetsView`, `ProDockTelemetry`):

| Widget | Description |
| :--- | :--- |
| **Clock & Day Progress** | Live time/date tile with a day-progress percentage popover |
| **CPU & Memory** | Real-time system CPU and memory usage via Mach APIs + Activity Monitor shortcut |
| **Battery** | Live battery percentage and charging indicator via `IOKit` |
| **Now Playing** | Current track info with play/pause, previous, and next controls (`MediaRemoteService`) |
| **Next Event** | Upcoming EventKit calendar event in the next 12 hours |
| **Pomodoro Timer** | Interactive 25-minute focus / 5-minute break timer |
| **Quick Notes** | Persistent scratchpad popover saved across restarts |
| **Clipboard History** | In-memory history of up to 20 recent copied text clips with one-click re-copy |

### AppSense & Custom Profiles

- **Custom Profiles:** Save multiple Dock layouts (pinned apps, pinned folders, and enabled widgets) for different workflows (e.g., *Coding*, *Design*, *Media*).
- **AppSense Auto-Switching:** Assign trigger applications to any profile so the Pro Dock automatically switches when a matching app becomes active.
- **Quick Switcher:** Switch profiles anytime from the profile chip on the Pro Dock or in **Settings → Pro Dock**.

### Window Preview Process Stats

- Displays real-time **CPU %** and **resident memory (MB)** for the hovered application directly in DockDoor's window preview header (`ProcessStatsSampler`).

<p align="right"><a href="#readme-top">Back to top ⬆️</a></p>

---

## Core DockDoor Features

### Live Window Previews

![DockDoor showing live window previews above the Dock](resources/web/previews-poster.webp)

Hover any app in the Dock to see all of its open windows—including minimized, hidden, and cross-Space/display windows—with close, minimize, fullscreen, and quit controls.

![A Dock preview with window controls above each thumbnail](resources/web/layout-default.webp)

### Alt+Tab Window Switcher

Hold <kbd>⌥</kbd> + <kbd>Tab</kbd> to browse every open window across apps with live previews and type-to-search filtering.

![The window switcher showing four windows](resources/web/switcher.webp)

### Command-Tab Overlay

Hold <kbd>⌘</kbd> + <kbd>Tab</kbd> to see the highlighted app's open windows above the native app switcher.

![Command-Tab with window previews above it](resources/web/cmd-tab.webp)

### Folder Pop, Music Controls & Gestures

<table>
  <tr>
    <td width="50%"><img src="resources/web/folder-pop.webp" alt="Folder Pop"><br><b>Folder Pop</b><br>Hover a folder in the Dock to browse, sort, and open its contents.</td>
    <td width="50%"><img src="resources/web/music-widget-poster.webp" alt="Music controls"><br><b>Music Controls</b><br>Hover a playing media app for playback controls and synced lyrics.</td>
  </tr>
  <tr>
    <td width="50%"><img src="resources/web/compact-list.webp" alt="Compact list"><br><b>Compact Mode</b><br>Streamlined title-only window list when Screen Recording is off or preferred.</td>
    <td width="50%"><img src="resources/web/window-gestures-poster.webp" alt="Window Gestures"><br><b>Window Gestures</b><br>Snap, minimize, and close windows with two-finger trackpad gestures.</td>
  </tr>
</table>

<table>
  <tr>
    <td width="50%"><img src="resources/web/layout-embedded.webp" alt="Embedded preview layout"><br><b>Embedded Controls</b><br>Choose Liquid Glass (macOS 26+), frosted, or clear styles.</td>
    <td width="50%"><img src="resources/web/settings-appearance.webp" alt="Appearance settings"><br><b>Appearance Settings</b><br>Customize thumbnail size, spacing, corner radius, and button layout.</td>
  </tr>
</table>

<p align="right"><a href="#readme-top">Back to top ⬆️</a></p>

---

## Build & Install

### Requirements
- **macOS 13.0+** (runtime minimum; **Xcode 27+** / **macOS 27+** SDK to build from source)

### Build from Xcode
1. Open `DockDoor.xcodeproj` in Xcode.
2. Select the **DockDoor** scheme and press **Cmd + R** to build and run.

### Build & Install Release via CLI
```bash
xcodebuild -project DockDoor.xcodeproj -scheme DockDoor -configuration Release -derivedDataPath /tmp/DockDoorDerivedData CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
rm -rf /Applications/DockDoor.app
ditto /tmp/DockDoorDerivedData/Build/Products/Release/DockDoor.app /Applications/DockDoor.app
codesign --force --deep --sign - /Applications/DockDoor.app
open /Applications/DockDoor.app
```

Then open **Settings → Custom Dock** and toggle **Enable Custom Dock**.

---

## Permissions & Privacy

- **Accessibility:** Required for window discovery, switching, and window management actions.
- **Screen Recording (Optional):** Required only for live/image window thumbnail previews; without it, DockDoor runs in **Compact Mode (Titles Only)**.
- **Zero Tracking:** No analytics, telemetry, or crash-reporting SDKs. All process metrics, AppSense detection, and Clipboard History stay 100% local on your Mac.

---

## License

Licensed under the **GNU General Public License v3.0** — see [LICENSE](LICENSE) for details.
Based on [ejbills/DockDoor](https://github.com/ejbills/DockDoor). Please consider supporting the original author at [dockdoor.net](https://dockdoor.net).

<p align="right"><a href="#readme-top">Back to top ⬆️</a></p>

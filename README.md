<div align="center">

<img src="Assets/Assets.xcassets/AppIcon.appiconset/AppIcon-iOS-Default-512x512@1x.png" alt="DockDoor Extended Logo" width="112"/>

# DockDoor Extended

**A custom multi-display macOS Dock with live window previews, built-in widgets, and AppSense profiles**

<a href="https://github.com/Abhijit-Birle/DockDoor-Extended">
  <img src="https://readme-typing-svg.demolab.com?font=Fira+Code&pause=1200&color=4F8EF7&center=true&vCenter=true&width=540&lines=Multi-display+Custom+Dock+with+magnification;8+interactive+widgets+right+in+your+Dock;AppSense+profiles+that+switch+by+active+app;Live+window+previews+%26+Alt%2BTab+switcher" alt="Typing animation" />
</a>

<br />

![License](https://img.shields.io/badge/license-GPL--3.0-4F8EF7?style=for-the-badge)
![Swift](https://img.shields.io/badge/Swift-5.10-FA7343?style=for-the-badge&logo=swift&logoColor=white)
![Xcode](https://img.shields.io/badge/Xcode-27%2B-007ACC?style=for-the-badge&logo=xcode&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-13%2B-2D2D2D?style=for-the-badge&logo=apple&logoColor=white)

<p>
  <a href="#-why-i-built-this">Why</a> ·
  <a href="#-highlights">Highlights</a> ·
  <a href="#-screenshots">Screenshots</a> ·
  <a href="#-everything-inside">Everything inside</a> ·
  <a href="#-run-it">Run it</a>
</p>

</div>

---

## 👋 Why I built this

I wanted a customizable multi-display Dock with built-in widgets, a persistent file tray, and workflow profiles—combined with DockDoor's live window previews and `Alt+Tab` switcher—all in one open-source Swift/AppKit app.

> 🛠️ Independent GPL-3.0 fork of [ejbills/DockDoor](https://github.com/ejbills/DockDoor). Not affiliated with or derived from the official closed-source [DockDoor Pro](https://pro.dockdoor.net) app.

## ✨ Highlights

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>🖥️ Multi-Display Custom Dock</h3>
      Run a custom Dock on all displays, primary only, or per-display edges (Bottom, Left, Right) with cosine hover magnification, auto-hide, and one-click native Dock import.
    </td>
    <td width="50%" valign="top">
      <h3>🧩 8 Built-in Dock Widgets</h3>
      Clock &amp; Day Progress, CPU &amp; Memory, Battery, Now Playing, Next Event, Pomodoro Timer, Quick Notes, and Clipboard History right inside your Dock.
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>✨ AppSense &amp; Profiles</h3>
      Save separate Dock layouts (apps, folders, widgets) for Coding, Design, or Media and let <b>AppSense</b> auto-switch profiles based on the active app.
    </td>
    <td width="50%" valign="top">
      <h3>🗂️ File Tray &amp; Live Previews</h3>
      Drag and drop files onto the persistent File Tray across restarts, browse pinned folders, and see live window thumbnails with real-time CPU &amp; memory stats.
    </td>
  </tr>
</table>

## 📸 Screenshots

<table align="center">
  <tr>
    <td align="center" width="50%"><img src="resources/web/previews-poster.webp" alt="Live Window Previews" /><br /><sub><b>Live Window Previews</b></sub></td>
    <td align="center" width="50%"><img src="resources/web/switcher.webp" alt="Alt+Tab Window Switcher" /><br /><sub><b>Alt+Tab Switcher</b></sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="resources/web/cmd-tab.webp" alt="Command-Tab Overlay" /><br /><sub><b>Command-Tab Overlay</b></sub></td>
    <td align="center" width="50%"><img src="resources/web/folder-pop.webp" alt="Folder Pop" /><br /><sub><b>Folder Pop</b></sub></td>
  </tr>
</table>

<details>
<summary><b>More screens</b></summary>
<br />

<table align="center">
  <tr>
    <td align="center" width="50%"><img src="resources/web/layout-default.webp" alt="Preview Window Controls" /><br /><sub><b>Window Controls</b></sub></td>
    <td align="center" width="50%"><img src="resources/web/music-widget-poster.webp" alt="Music Controls" /><br /><sub><b>Music Controls</b></sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="resources/web/compact-list.webp" alt="Compact Mode" /><br /><sub><b>Compact Mode</b></sub></td>
    <td align="center" width="50%"><img src="resources/web/window-gestures-poster.webp" alt="Window Gestures" /><br /><sub><b>Window Gestures</b></sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><img src="resources/web/layout-embedded.webp" alt="Embedded Controls" /><br /><sub><b>Embedded Layout</b></sub></td>
    <td align="center" width="50%"><img src="resources/web/settings-appearance.webp" alt="Appearance Settings" /><br /><sub><b>Appearance Settings</b></sub></td>
  </tr>
</table>

</details>

## 📦 Everything inside

<details>
<summary><b>Custom Multi-Display Dock &amp; File Tray</b></summary>

- Per-display enable/disable and edge assignment (`Bottom`, `Left`, `Right`)
- Adjustable icon size (`32–96 pt`), hover magnification (`1.1×–2.2×`), corner radius, and auto-hide delay
- One-click import of pinned apps &amp; folders from `~/Library/Preferences/com.apple.dock.plist`
- Pinned folders with scrollable content popover and Trash open/empty actions
- Drag-and-drop persistent File Tray saved across restarts
</details>

<details>
<summary><b>Built-in Interactive Widgets</b></summary>

- **Clock &amp; Day Progress:** live time, date, and day-progress bar
- **CPU &amp; Memory:** real-time Mach system CPU &amp; memory pressure + Activity Monitor shortcut
- **Battery:** live charge percentage and charging state via `IOKit`
- **Now Playing:** current track &amp; playback controls via `MediaRemoteService`
- **Next Event:** upcoming EventKit calendar event in the next 12 hours
- **Pomodoro Timer:** 25-minute focus / 5-minute break timer
- **Quick Notes:** persistent scratchpad saved in `UserDefaults`
- **Clipboard History:** in-memory history of up to 20 recent text clips (cleared on quit)
</details>

<details>
<summary><b>AppSense, Preview Stats &amp; Core DockDoor</b></summary>

- **AppSense Profiles:** auto-switch Dock layouts when trigger apps become active
- **Preview Process Stats:** live CPU % and resident memory (MB) badge in window preview headers
- **Core DockDoor:** live window previews, `Alt+Tab` switcher, `Cmd+Tab` window overlay, trackpad gestures, and AppleScript/CLI support
</details>

<details>
<summary><b>Permissions &amp; Privacy</b></summary>

- **Accessibility:** required for window discovery, switching, and window actions
- **Screen Recording (Optional):** required only for live/image window thumbnails; without it, DockDoor uses **Compact Mode (Titles Only)**
- **Zero Tracking:** no analytics, telemetry, or crash-reporting SDKs; all stats and clipboard history stay local on your Mac
</details>

## 🧰 Built with

![Swift](https://img.shields.io/badge/Swift-FA7343?style=flat-square&logo=swift&logoColor=white)
![SwiftUI](https://img.shields.io/badge/SwiftUI-0D96F6?style=flat-square&logo=swift&logoColor=white)
![AppKit](https://img.shields.io/badge/AppKit-000000?style=flat-square&logo=apple&logoColor=white)
![Xcode](https://img.shields.io/badge/Xcode-007ACC?style=flat-square&logo=xcode&logoColor=white)

## 🚀 Run it

### Option 1 — Xcode
1. Open `DockDoor.xcodeproj` in **Xcode 27+** on macOS.
2. Select the **DockDoor** scheme and press **Cmd + R**.

### Option 2 — Build & Install Release via CLI
```bash
xcodebuild -project DockDoor.xcodeproj -scheme DockDoor -configuration Release -derivedDataPath /tmp/DockDoorDerivedData CODE_SIGNING_ALLOWED=NO ONLY_ACTIVE_ARCH=YES build
rm -rf /Applications/DockDoor.app
ditto /tmp/DockDoorDerivedData/Build/Products/Release/DockDoor.app /Applications/DockDoor.app
codesign --force --deep --sign - /Applications/DockDoor.app
open /Applications/DockDoor.app
```

Then open **Settings → Custom Dock** and toggle **Enable Custom Dock**.

---

## 📄 License

Licensed under **GNU GPL v3.0** — see [LICENSE](LICENSE).
Based on [ejbills/DockDoor](https://github.com/ejbills/DockDoor).

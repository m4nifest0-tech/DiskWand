# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

## [1.10.0] - 2026-12-31

### Added
- **App icons** — the sections that free up space, Restore and the Dry Run preview show the icon of the app each item belongs to. If the app cannot be identified with certainty, the file or folder icon stays.
- **App names** — in Smart Clean and Cache & Temp Files the app name replaces identifiers such as "com.company.app"; the full path stays below it.

### Changed
- **Liquid Glass design** — on macOS 26 and later the sidebar, toolbar and buttons use the macOS glass material. Colors and accents are still those of m4nifest0 Design; titles and numbers use the system font, paths use JetBrains Mono. On macOS 14 and 15 the app uses the materials of those versions.
- **Sidebar** — sections are arranged in groups, with their full names.
- **Overview** — free space comes first, with direct access to Smart Clean, aligned system information and quick access to the six most used sections.
- **Action bar** — in the cleaning sections, selection, Dry Run and Clean are in a floating bar below the list. The button that repeats the scan is in the toolbar.

## [1.9.1] - 2026-12-31

### Fixed
- **Crash in 1.9.0** — the app quit by itself when you opened a section with checkboxes, as soon as results appeared. Before every release, a new check now looks for this error in all screens and draws the shared components with sample data.

## [1.9.0] - 2026-12-31

### Added
- **DiskWand updates itself** — "Update and relaunch", in Overview, Updates and the menu bar, downloads the new version, checks its signature, replaces the app and reopens it. In Settings you can turn on automatic installation when you quit the app. Moving from 1.8.0 to this version is still a manual step.
- **Permissions in Settings** — shows whether Full Disk Access is active, what the permissions are for and when they are requested. A reminder in Overview, which you can dismiss, explains the right steps for your macOS version, including 27.3, which changed them.
- **Permission lost after an update** — DiskWand notices it and explains how to grant it again.

### Changed
- **New design** — colors, borders, titles and paths follow m4nifest0 Design, in light and dark mode. Titles, paths and sizes use JetBrains Mono, bundled with the app.
- **m4nifest0 accent** — the new default color for anyone who never chose one; the others are still available in Settings.
- **Contrast** — if Increase Contrast is on in macOS, secondary text and borders become more prominent. In SSD Health each status level has its own icon, not just a color.
- **Stable signature** — releases are always signed with the same certificate, so macOS recognizes DiskWand and keeps Full Disk Access from one version to the next. When you move to this version you need to grant it one last time: remove DiskWand from the list with − and add it again.
- **Fewer password requests** — in Smart Clean the DNS cache is no longer preselected, the uninstaller asks for the password only once even when it deletes receipts, and the password is no longer requested when App Management is what blocks the operation, because it would not help.
- **Reason for each request** — the password dialog and the requests for Desktop, Documents, Downloads and external disks say why DiskWand needs access.

### Fixed
- **Inaccessible folders warning** — the app asked for Full Disk Access even when it was already active.

## [1.8.0] - 2026-12-30

### Changed
- **The app is now called DiskWand** — settings, statistics and the Restore list carry over. To update: quit the previous version, also from the menu bar, move it from Applications to the Trash and put `DiskWand.app` in Applications. Then check that DiskWand is enabled in Full Disk Access.
- **English is the default language** — this applies if you never chose a language; if you did, your choice is kept. Italian is still available in Settings.
- **The repository is now called DiskWand** — the previous addresses redirect to the new one, also for the update check in version 1.7.0.
- **Hide Dock icon** — it now applies when the window is closed: while the window is open the icon stays in the Dock, because without it macOS does not show the app's menus.

### Fixed
- **Menu bar of another app** — with the Dock icon hidden, the menu bar kept the name and menus of the previous app, and clicking them switched back to it.

## [1.7.0] - 2026-12-30

### Added
- **Stop** — Duplicate Files and Disk Explorer scans can be stopped, and they stop by themselves when you change folder or section.
- **New versions of the app** — Updates compares the version in use with the latest release on GitHub, and also reports it in Overview and in the menu bar. The daily check can be turned off in Settings; download and installation are still manual.
- **Auto-select for duplicates** — suggests which copies to delete, keeping the oldest or the newest one, and always leaves at least one per group. It deletes nothing by itself. If you select every copy of a file by hand, the confirmation tells you.
- **Low disk space alert** — a notification when free space drops below a threshold (20 GB, which you can change or turn off in Settings).
- **Restore** — a new section that puts back in its original location what the app moved to the Trash, until the Trash is emptied. It never overwrites: if the location is taken, you can restore the item under another name. It works for items cleaned with this version or later.
- **Dry Run** — in the cleaning sections, shows what would be moved to the Trash or permanently deleted, without touching anything, and exports the list as CSV or JSON.
- **Hidden Space** — a new section with iPhone and iPad backups, Xcode device support and simulators, and package manager caches (Gradle, Maven, Cargo, pnpm…). Docker, Mail and Messages are only reported. Nothing is preselected, and personal data is scanned only if you turn it on.
- **Browser privacy** — in the Browsers section, history and cookies of Safari, Chrome, Brave and Edge, and Firefox cookies. Off by default and available only while the browser is closed.
- **Complete uninstaller** — also finds group containers, scripts, cookies, ByHost preferences, launch services, privileged helpers, files in `/Library` and files installed by the same `.pkg` package. Only certain leftovers are preselected: the others have a note explaining why you should check them.

### Changed
- **Faster Duplicate Files** — files of the same size are first compared on their first 64 KB, and read in full only if those match.
- **Lighter scans** — duplicates, Disk Explorer, apps, caches and Mail attachments scan a few items at a time and at a lower priority, so the interface stays responsive.
- **License** — the proprietary license now states precisely what is allowed: reading the code and using the official releases for personal, non-commercial purposes. Commercial use, modification, reuse and redistribution require written permission.
- **README in English** — the README is now in English and lists the actions that cannot be undone from the Trash. The new `SECURITY.md` explains how to report a vulnerability privately.

### Fixed
- **Hard links and APFS clones in duplicates** — several hard links to the same file were listed as copies to delete, inflating the reclaimable space. They now count as a single file; APFS clones are still listed and flagged, but no longer counted as reclaimable space.
- **File listed as a duplicate of itself** — if you chose a folder and one of its subfolders, every shared file was listed as a duplicate. Files with read errors could also be treated as identical to each other: they are now ignored.
- **Hangs with external commands** — a command with a lot of output (such as a Homebrew update) could hang forever. Read-only commands now also have a time limit.
- **Disk Explorer** — when you changed folder during a scan, entries of the previous folder could appear.
- **Package sizes** — folder sizes ignored the content of packages (`.app`, `.xcarchive`, `.photoslibrary`…), which were counted as 0 bytes: caches, Trash, Xcode archives and leftover files looked smaller than they were.
- **Empty Trash** — if you selected "Trash" in Smart Clean or Cache & Temp Files, `~/.Trash` was "moved to the Trash" (without being emptied) but still counted as freed space. The Trash is now really emptied (permanent deletion, with a warning in the confirmation), and freed space counts only the bytes actually deleted.
- **Caches deleted together with the Trash** — if you selected the Trash along with other items, those were first moved to the Trash and then permanently deleted with the rest. The Trash is now emptied first, and the other items can still be recovered.
- **Freed space counted twice** — what the app moves to the Trash is counted once, not again when the app empties the Trash.
- **Trash errors and permissions** — in Smart Clean and Cache & Temp Files, the items that could not be deleted and the DNS cache result disappeared at once, cleared by the new scan. If Full Disk Access is missing, the Trash is now reported as unreadable instead of not being listed.
- **Items with the same name in the Trash** — when you uninstalled an app or disabled a login item with administrator privileges, an item with the same name already in the Trash was permanently deleted. Both are now kept.
- **Leftovers of apps with an invalid identifier** — an app whose identifier was empty or contained a path could cause a whole folder to be listed as a leftover, for example all of `~/Library/Caches`.
- **App version** — the bundle always reported version 1.0: `Scripts/build_app.sh` now uses the version of the latest release in the CHANGELOG.

## [1.6.0] - 2026-10-15

### Added
- **Memory** — a new section: RAM overview (wired/active/compressed/inactive/free) and a "Free Inactive Memory" action (`purge`, with administrator privileges).
- **Browsers** — a new section: Safari, Chrome, Brave, Firefox and Edge caches (only the folders the browser can recreate by itself, never history, cookies, passwords or bookmarks).

## [1.5.0] - 2026-09-09

### Added
- **System Data** — a new section: local APFS snapshots (Time Machine) with immediate deletion, QuickLook thumbnail and CoreSimulator caches, and Spotlight index rebuild.
- **SSD Health** — a new section: internal drive status with a green/yellow/red indicator based on SMART, model, TRIM and available space; temperature, TBW and power-on hours if `smartctl` (smartmontools) is installed.

## [1.4.0] - 2026-09-02

### Added
- **System information** (Overview) — a new section with processor (model and Performance/Efficiency cores), memory, storage capacity, battery and network.

### Fixed
- Opening the app from the menu bar opened a second window instead of bringing the existing one to the front when the Dock icon was hidden.
- The menu bar panel showed no highlight when the pointer was over its items.

## [1.3.0] - 2026-09-02

### Added
- **Quick Look preview** — a preview button (eye) next to files in Mail Attachments, Large Files, Duplicate Files and Disk Explorer: it opens the native macOS Quick Look panel, so you can see the content of a file before deciding to delete it.

## [1.2.0] - 2026-09-02

### Added
- **Sidebar search** — quickly finds a section by name or synonym (for example, "duplicates" or "copies").
- **PDF report export** (Overview) — a preview of the PDF before saving, with logo, disk space, total space freed and system information (Mac model, macOS version); an in-app notification when the export is complete.
- **Search in Intel Apps on ARM** — filters the list of apps by name.

### Changed
- **Disk Explorer** — the Graphic view now shows a proportional ring with rounded ends and an interactive legend (select/navigate) instead of the rectangle treemap.

## [1.1.0] - 2026-09-02

### Added
- **Disk Explorer** — browse the disk folder by folder, in List or Graphic view (treemap: rectangles with an area proportional to size).
- **Mail Attachments** — a dedicated section (previously a category in Cache) for the Mail.app attachment cache.
- **Menu bar** — free and freed space at a glance, with quick access to the main window or to Smart Clean.
- **Hide Dock icon** (Settings) — the app stays accessible from the menu bar.
- **Keyboard shortcuts** — ⌘1–⌘9 for the sections, ⌘, for Settings.

## [1.0.3] - 2026-08-31

### Added
- **Overview** — disk space (used/free), total space freed by the app over time, quick access to all sections.
- **Smart Clean** — the same safe scan as Cache (plus the system DNS cache flush), with everything preselected except the Trash: just review and confirm once.
- **Large Files** — finds the largest files in the folders you choose, with a selectable minimum size (100 MB–5 GB).
- **Login Items** — lists launch agents (user and system LaunchAgents) and lets you disable them.
- **Excluded folders** (in Settings) — folders that the cache, duplicate and large file scans never touch.

### Fixed
- The Uninstaller failed silently on apps owned by root (common among those downloaded from the Mac App Store), with no visible error and no way to complete the operation. Now, if the normal move fails because of permissions, it retries with administrator privileges, and the error message stays visible instead of disappearing at once.
- Several sections (Updates, Cache, Duplicates, Large Files, Intel Apps, Login Items) centered all their content, including the button bar at the top, instead of keeping the buttons at the top and centering only the content below.
- The sidebar width is now constrained explicitly, so a section with a wide layout (such as the Uninstaller) can no longer squeeze it below a readable width.
- The update check shows a real progress percentage (completed/total checks), not an indeterminate animation.

## [1.0.2] - 2026-08-31

### Fixed
- The appearance (System/Light/Dark) stayed locked on the last forced value when you went back to "System", because `.preferredColorScheme()` (SwiftUI) and `NSApp.appearance` (AppKit) both managed the same state.

## [1.0.1] - 2026-08-31

### Fixed
- Changing the appearance (System/Light/Dark) in Settings did not actually apply the theme: it is now set at system level (`NSApp.appearance`).
- The chosen accent color was not applied to the sidebar selection, which always stayed blue (the system color).

## [1.0.0] - 2026-08-31

### Added
- First release: a native macOS app (SwiftUI, Apple silicon) that frees up space and keeps your Mac clean.
- **Cache and temporary files** — per-app caches, logs, Trash, Xcode DerivedData/Archives, npm/pip caches, downloaded installers.
- **Intel Apps on ARM** — finds apps without an `arm64` slice and can remove the Intel part of universal apps to save space.
- **Duplicate files** — detection by SHA256 hash in the folders you choose.
- **Uninstaller** — removes an app and its known leftover files.
- **Updates** — checks for and installs updates for Homebrew packages and Mac App Store apps (through `mas-cli`).
- **Settings** — language (Italian/English) and theme (System/Light/Dark plus accent color).
- No automatic permanent deletion: every cleanup moves items to the Trash.

[1.10.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.10.0
[1.9.1]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.9.1
[1.9.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.9.0
[1.8.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.8.0
[1.7.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.7.0
[1.6.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.6.0
[1.5.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.5.0
[1.4.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.4.0
[1.3.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.3.0
[1.2.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.2.0
[1.1.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.1.0
[1.0.3]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.0.3
[1.0.2]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.0.2
[1.0.1]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.0.1
[1.0.0]: https://github.com/m4nifest0-tech/DiskWand/releases/tag/v1.0.0

# DiskWand

A native macOS app that frees up disk space and keeps your Mac clean, in the style of
CleanMyMac. The interface is in English by default and also available in Italian.

See the [CHANGELOG](CHANGELOG.md) (in Italian) for the version history.

## Download

Requires macOS 14 Sonoma or later on a Mac with Apple silicon.

Download `DiskWand.app.zip` from the latest
[release](https://github.com/m4nifest0-tech/DiskWand/releases/latest), unzip it and move
`DiskWand.app` to Applications.

Up to version 1.7.0 the app was named PuliziaMac, and so were its downloads. When you update
from one of those versions:

1. Quit PuliziaMac, also from the menu bar.
2. Move `PuliziaMac.app` from Applications to the Trash. Do not delete its preferences:
   DiskWand keeps using them, so your settings, statistics and Restore list carry over.
3. Open DiskWand and check that it is enabled in Full Disk Access (see
   [Required permissions](#required-permissions)).

The app is not signed with an Apple Developer account or notarized, so macOS blocks it the
first time you open it, warning that it cannot verify where it comes from. Only if you
downloaded it from the release page above, allow it as follows:

- **macOS 15 Sequoia and later**
  1. Open DiskWand once and close the warning without moving the app to the Trash.
  2. Go to System Settings → **Privacy & Security** and scroll down to **Security**.
  3. Click **Open Anyway**, then confirm and enter your password. The button stays
     available for about an hour after you try to open the app.
- **macOS 14 Sonoma**: right-click the app → **Open**, then confirm. This shortcut
  [no longer works](https://developer.apple.com/news/?id=saqachfa) from macOS 15 onwards.

You only need to do this once. Apple also
[describes the procedure](https://support.apple.com/en-us/102445).

## Features

1. **Overview**: disk space (used/free, with a ring gauge), total space freed by
   DiskWand over time, quick access to the most used sections, and PDF report export with a
   preview before saving. The sidebar has a search field that finds a feature by name or
   synonym (for example, "copies" finds Duplicate Files).
2. **Menu bar**: an icon showing free and freed space at a glance, with quick access to the
   main window (or straight to Smart Clean) without keeping it open. An alert warns you when
   free space drops below the threshold chosen in Settings.
3. **Smart Clean**: runs the same safe scan as Cache & Temp Files, plus a system DNS cache
   flush, but preselects everything except the Trash. You review the list and confirm once
   instead of choosing category by category. It deliberately does **not** include duplicates
   or large files: those require you to choose folders by hand and may contain personal
   documents, not just caches.
4. **Cache & Temp Files**: per-app caches, logs, Trash, Xcode DerivedData/Archives, npm/pip
   caches, and downloaded installers (`.dmg`/`.pkg`/`.zip` in `~/Downloads`).
5. **Intel Apps on ARM**: finds apps without an `arm64` slice (which only run through
   Rosetta 2), with search by name. For **universal** apps (containing both Intel and ARM
   code) you can also remove the Intel part to save space. **There is no automatic backup**:
   some apps, especially those with anti-tampering protection, may stop working and need to
   be reinstalled. Mac App Store apps are always excluded from this operation.
6. **Duplicate Files**: finds files with identical content (SHA256 hash) in the folders you
   choose. Hard links to the same file are not treated as duplicates, and APFS clones (such
   as those created with "Duplicate" in Finder) are flagged, because deleting just one of
   them frees no space. **Auto-select** suggests which copies to delete, keeping the oldest
   or the newest one: it always leaves at least one per group and deletes nothing by itself.
7. **Large Files**: finds the largest files in one or more folders you choose, with a
   selectable minimum size (100 MB–5 GB).
8. **Disk Explorer**: browses the disk folder by folder (like DaisyDisk/OmniDiskSweeper)
   with the real size of every entry, to find used space anywhere, not just in the fixed
   categories of the other sections. Available as a **list** or as a **chart** (a ring
   proportional to size, with an interactive legend for selecting or navigating).
9. **System Data**: items that macOS groups under "System Data" in its storage settings:
   local APFS Time Machine snapshots (which can be deleted right away to free space),
   QuickLook thumbnail cache, CoreSimulator cache (Xcode), and Spotlight index rebuild
   (requires administrator privileges).
10. **SSD Health**: internal drive status with a green/yellow/red indicator: SMART status,
    model, TRIM and available space. Temperature, TBW written and power-on hours are shown
    if `smartctl` (smartmontools) is installed, although the internal SSD of Apple silicon
    Macs often does not expose this data because of its proprietary interconnect.
11. **Memory**: RAM overview (wired/active/compressed/inactive/free) with a usage ring, and
    a "Free Inactive Memory" action (`purge`, requires administrator privileges; the effect
    depends on what can actually be reused at that moment).
12. **Browsers**: Safari, Chrome, Brave, Firefox and Edge caches (only the folders that the
    browser can recreate by itself). An optional privacy panel, **off by default**, also
    lists browsing history and cookies for each profile and moves the ones you pick to the
    Trash, only while the browser is closed. Firefox history is not included because it
    shares a file with bookmarks. Passwords and bookmarks are never touched.
13. **Mail Attachments**: cache of attachments downloaded or opened in Mail.app (not the
    actual attachments in the message database: removing this cache does not delete email).
14. **Uninstaller**: removes an app and its known leftover files (preferences, caches,
    application support, logs, saved state, containers). It also finds group containers,
    launch agents and daemons, privileged helpers, files in `/Library` and files installed
    by the same `.pkg`: these may be shared with other apps or users, so they are labeled
    and never preselected. If the app is owned by root, which
    is common for Mac App Store apps, it retries with administrator privileges.
15. **Login Items**: lists launch agents (user and system LaunchAgents) and lets you disable
    them. It does not cover the classic "Login Items" in System Settings, which use an
    internal format that Apple does not document.
16. **Updates**: checks for and installs updates for Homebrew packages and Mac App Store
    apps (through `mas-cli`, if installed). There is no generic, reliable way to check other
    apps for updates: use each app's own menu. DiskWand also updates itself: one click
    downloads the new version from GitHub, checks its signature, replaces the app and
    relaunches it.
17. **Settings**: language (Italian/English, applied to the whole interface without
    restarting), theme (System/Light/Dark plus a choice of 8 accent colors), folders
    excluded from scans, low disk space alert threshold, daily check for new DiskWand
    versions, their automatic installation when you quit the app, and an option to hide the Dock icon when the window is closed (the app stays
    accessible from the menu bar).
18. **Restore**: lists the items DiskWand moved to the Trash and puts them back where they
    were, until the Trash is emptied. It never overwrites: if something else is now in the
    original location, you can restore the item under another name. Only items cleaned with a
    version that includes this feature are listed.
19. **Dry Run**: every section that cleans a selection of files has a button that shows what
    would be moved to the Trash or permanently deleted, without touching anything, and
    exports the list as CSV or JSON.
20. **Hidden Space**: large data the other sections do not touch, such as iPhone and iPad
    backups, Xcode device support and simulators, and package manager caches (Gradle, Maven,
    Cargo, pnpm and others). Docker, OrbStack, Colima, Mail and Messages are reported but
    never modified. Nothing is preselected, and personal data (backups, Mail, Messages) is
    scanned only if you turn it on.

Keyboard shortcuts: **⌘1**–**⌘9** open, in order, Overview, Smart Clean, Cache & Temp Files,
Intel Apps on ARM, Duplicate Files, Large Files, Disk Explorer, Mail Attachments and
Uninstaller. **⌘,** opens Settings.

## Safety

Cleanups move items to the macOS Trash, so you can recover them (from Finder or from the
Restore section) until it is emptied.
These actions **cannot be undone** from the Trash:

- emptying the Trash;
- deleting local APFS snapshots;
- removing the Intel part of a universal app;
- deleting Xcode simulators;
- deleting an app's installation receipts (optional, off by default).

Keep an up-to-date backup and review the list before confirming.

## Required permissions

macOS blocks access to protected folders (Desktop, Documents, Downloads, Mail and others)
until you grant DiskWand **Full Disk Access**:

1. Open System Settings → Privacy & Security → Full Disk Access.
2. Turn on DiskWand, or add it with **+** if it is not listed. On macOS 27.3 and later you
   always have to add it with **+**, and macOS first suggests choosing single folders: with
   that option DiskWand scans only those folders.
3. Quit DiskWand and open it again.

DiskWand works without this permission, but skips the protected folders. Settings →
Permissions shows whether it is active. If it stops working after an update, remove DiskWand
from the list with **−** and add it again.

Two more requests appear only when an operation needs them:

- **App Management**, to uninstall other apps or remove their Intel part;
- the **administrator password**, for system operations and files owned by other users. The
  macOS dialog states the reason, and DiskWand never sees or stores the password.

## Security

To report a vulnerability, follow the [security policy](SECURITY.md). Please do not open a
public issue.

Updates are installed with [Sparkle](https://sparkle-project.org) only if they carry the EdDSA
signature of the DiskWand releases. The private key is not in this repository.

## License

DiskWand includes Sparkle, distributed under its own
[MIT license](https://github.com/sparkle-project/Sparkle/blob/2.x/LICENSE).

DiskWand is proprietary software: the source code is public for reference, but it is
**not open source**. You may run the official releases for personal, non-commercial use.
Commercial use, modification, code reuse and redistribution require prior written
permission. See [LICENSE](LICENSE) for the full terms.

The app bundles the [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono) font,
licensed under the [SIL Open Font License 1.1](Sources/DiskWand/Resources/Fonts/OFL.txt).

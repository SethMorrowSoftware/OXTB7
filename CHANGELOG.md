# Changelog

What changed in each OXTB7 release, newest first. The same notes are on
[the releases page](https://github.com/SethMorrowSoftware/OXTB7/releases),
where the downloads are; Help > Release Notes in the IDE opens it.

## 7.4.5 (2026-12-21)

OXTB7 7.4.5 makes the IDE OXTB7's own, from the Help menu and the About box to every dialog, and fixes the IDE's windows in a dark desktop. Every window is now pictured in light and dark on each Linux build, and those pictures found most of the fixes below.

### Fixed

- **Help menu**: it was OXT Lite 7's cut of LiveCode 7.1.4's menu. It opened LiveCode's release notes, LiveCode's licence, Revolution 4.5's user guide from 2010 and livecode.com pages that are gone. It now holds Start Center, Dictionary, Resource Center, User Guide, Forums, OXTB7 Website, Report a Bug, Release Notes (OXTB7's), LiveCode 7.1.4 Release Notes, License, Check for Updates and About OXTB7. On macOS, About OXTB7 is in the application menu.
- **About box**: it said "About Revolution", "Community Edition" and "© 2000-2010 RunRev Ltd.". It now says "About OXTB7", "OpenXTalk Beyond 7" and "© LiveCode Ltd. and the OXTB7 contributors".
- **User Guide**: Help > User Guide opens OXTB7's own guide: a first stack, every window, finding errors, standalones and keyboard shortcuts.
- **License**: Help > License now includes OXTB7's additional term.
- **Start Center**: an error stopped it before it drew its logo and your recent stacks. It draws them now, its links are OXTB7's, its four samples open again, and its words read in a dark IDE.
- **Resource Center**: it is back in the Help menu. Its sample stacks open from the files that come with OXTB7. Before, each tried a download from RunRev's servers, which are gone. Its "ceiling" sample works again.
- **The IDE's words**: dialogs, the Message Box, Preferences, Standalone Settings, Plugin Settings, the macOS Finder, printing and exported files say OXTB7 where they said Revolution, LiveCode or OXT Lite. The app icon is OXTB7's. File > Share This Stack is gone, since RevOnline has closed.
- **Project Browser** opened empty on a first start, and **the Inspector** could not open on Linux and Windows after a toolbar menu error. Both are fixed.
- **Preferences**: Reset All Preferences to Defaults works again, and the Updates pane opens on a first start.
- **View > Rulers froze the IDE on Linux.** It no longer does, and the horizontal ruler is 16 pixels tall again.
- **Tools palette**: the colour and line-size menus no longer sit on top of each other.
- **Standalone builder**: a stack whose name has an apostrophe, such as "Bob's Game", now builds. A name with a quote and a command in it could run that command on the computer that built the standalone; every name and folder is now quoted. With no organisation set, a Mac bundle identifier is `com.<name>`, not `com..<name>`.
- **Standalone Settings**: the Windows pane's "Enable Hi-DPI scaling" box shows the stack's own setting (it always looked unticked). The panes say macOS and Linux. The BSD, SteamOS and Haiku panes say "Build for:", and say why when this download has no engine for that system. Labels cut off on Linux fit.
- **Dark mode**: these windows now read in a dark IDE: the Script Editor, Preferences, the Inspector (Geometry, the table grid, Graphic Effects), the Dictionary, the Message Box's Multiple Lines, the script error window, the Message Watcher, Replicate, Change Case, the Start Center, the Resource Center and the Clear buttons.
- **Legacy database drivers**: Preferences > Compatibility no longer downloads and runs a stack from an address OXTB7 does not control. Drivers you already installed keep working.
- **Plugins**: the sample plugin says OXTB7. GoRevNet, which downloaded a stack over plain http and opened it, is no longer included.
- **Dictionary**: it no longer asks RunRev's servers, which are gone, for user notes on every entry.
- **Linux text at a scale**: on a screen that is not 96 dpi, in a stack whose scaleFactor is not 1, and in a snapshot taken at a size, each letter was drawn larger than its place, so words ran together and their bottoms were cut off. They are drawn at the right size and place now.

### New

- **Interface size (Linux)**: Preferences > Appearance > Interface size draws OXTB7 at 125%, 150%, 175% or 200%, for a large or dense screen. Every window grows at once, with its words, its pictures and the Tools palette's tools, and so do the stacks you are making. 100% is the default and looks as before. Stacks keep their sizes, and standalones are not affected.
- **Text size for Answer and Ask**: a script can set `the dialogTextSize of stack "Answer Dialog"` (or `"Ask Dialog"`) to a size from 6 to 72. With none set, the dialogs are as before.
- **Nightly builds**: a pre-release of main every night, which the downloads page offers beside the release.
- **More testing**: every Linux build pictures each IDE window in light and dark, and fails if a picture shows an old product name, cut-off words or unreadable text.
- **Linux with no display**: the engine says why it cannot start, instead of only GTK's message.

### Compatibility

Five fixes change how stacks are drawn on some desktops. Scripts read the same colours and properties as before, and a light desktop looks as it did in 7.4.4, except for the check box fix on Linux:

- **Dark Linux themes**: the selected line of a list was dark on dark. It is drawn white. Disabled labels are dimmed, not etched brighter.
- **Linux**: the words of check boxes and radio buttons keep the tails of g, p and y.
- **Dark desktops**: a stack's own colours are kept, in the IDE and in standalones. Uncoloured words on a light background that the stack paints are drawn black.
- **Dark Linux desktops**: a stack's black words on the theme's dark buttons and menus, and on flat buttons, are drawn light.
- **Linux screens that are not 96 dpi**: words are drawn at their right width, a little narrower than in 7.4.4 on a denser screen and a little wider on a less dense one.

Once Interface size is set to anything but 100% (or a script sets `the pixelScale`), the screenRect, the working screenRect and the windowBoundingRect on Linux are in a stack's pixels, as on Windows and macOS. Until then they are what they were in 7.4.4.

Everything else, on every platform, works as in 7.4.4.

### Downloads

One ready-to-run IDE for each platform: unpack it and start `oxtb7` (on macOS, `oxtb7.app`). Windows 64-bit and 32-bit, macOS (Apple Silicon and Intel), Linux x86_64, x86, ARM64 and ARM, FreeBSD x86_64, Haiku x86_64, plus `OXTB7-runtimes.zip` with every platform's standalone engines. The macOS app is not signed or notarized: the first time, right-click it and choose Open.

## 7.4.4 (2026-12-21)

OXTB7 7.4.4 fixes the IDE in dark mode, brings back the Project Browser and the Inspector's panes, draws text on Linux at LiveCode 7.1.4's sizes, and makes the Tools palette open cleanly.

### Fixed

- **Dark mode (macOS, Windows and dark Linux themes)**: the toolbar and Tools palette icons were dark lines on a dark bar and could hardly be seen. Each Modern look now has a light-line set of icons that it uses in dark mode. The About box was blank in dark mode (white words on white); its words show now.
- **Linux: text cut off in IDE windows**: labels in Preferences, Standalone Settings, the Start Center and the Dictionary were cut short ("roperty labels are:", "Getting Sta"). OXT Lite 7 had drawn text about half again as wide as LiveCode 7.1.4. Text is drawn at LiveCode 7.1.4's sizes again, and the IDE uses Helvetica 12 on Linux as LiveCode did.
- **Tools palette: error on Run or Edit**: clicking Run or Edit on the modern palette showed "can't set layer". Fixed. The palette also opens in one step now, instead of showing the classic palette first and then redrawing (most visible on a Raspberry Pi).
- **Tools &gt; Project Browser opened nothing**: its stack was missing. It is back, and it no longer lists the IDE's own libraries as your stacks.
- **Inspector: most panes could not be reached**: a fixed row of icons replaced the Section menu, so Graphic Effects, Icons &amp; Border, Geometry, Contents, Table and other panes were out of reach. The Section menu is back and lists the selected object's panes, as in LiveCode 7.1.4.
- **Application Overview: the right-click menu did nothing**: a script error left Property Inspector, Edit Script, Cut, Copy, Paste and the other items dead. They work again.
- **Android builder wrote passwords to a log**: building for Android wrote the jarsigner command, with the keystore and key passwords, to `/tmp/androidbuild.log`. That logging is removed, along with other leftover trace logs in the Application Overview.
- **Middle clicks in your stacks**: a middle click on your own stack in run mode switched the IDE to the edit tool, so your stack never got it. Your stack gets its middle clicks again, as in LiveCode 7.1.4; the switch still works in edit mode and on the IDE's own windows.
- **Linux: shell() could report -1** for a command that had already finished, when the engine ran with no display (`-ui`). Fixed.
- **Linux: no more `[stub]` lines** printed at every start. Set `OXTB7_STUB_LOG` to see them again.

### New

- **A downloads page**: https://sethmorrowsoftware.github.io/OXTB7/ offers the current release for every platform, and the newest pre-release beside it when there is one.
- **License**: an additional term under GPLv3 section 7(b) asks anyone who passes on the OXTB7 contributors' own work to keep its credits (`ADDITIONAL-TERMS.md`). It asks nothing of apps or stacks made with OXTB7.
- **More testing**: LiveCode 7's own engine tests (about 2,900 checks) now run on every Linux build, beside new IDE tests for each fix above.

### Compatibility

Two fixes put back LiveCode 7.1.4's behaviour, which a stack can notice:

- **Linux (and FreeBSD and Haiku) text sizes**: a stack laid out on Linux under OXT Lite 7 or OXTB7 7.4.2 or 7.4.3 shows its text about a quarter smaller than before, at the size its script asks for, as on Windows and macOS. Where a stack sets no font, Linux now uses Helvetica (Liberation Sans or Nimbus Sans) instead of DejaVu Sans.
- **Middle clicks**: in run mode your stack receives button 2's `mouseDown`, `mouseUp` and related messages again.

Everything else, on every platform, works as in 7.4.3.

### Downloads

One ready-to-run IDE for each platform: unpack it and start `oxtb7` (on macOS, `oxtb7.app`). Windows 64-bit and 32-bit, macOS (Apple Silicon and Intel), Linux x86_64, x86, ARM64 and ARM, FreeBSD x86_64, Haiku x86_64, plus `OXTB7-runtimes.zip` with every platform's standalone engines. The macOS app is not signed or notarized: the first time, right-click it and choose Open.

## 7.4.3 (2026-12-14)

OXTB7 7.4.3 brings a modern, OXT-Beyond-style IDE look (with the old one a click away), new platforms (SteamOS, FreeBSD and Haiku standalones), every platform's engines in one download, and fixes for Linux desktops.

### New

- **The modern look, in hunter green (the new default)**: a light toolbar of clean line icons with text labels, and a Tools palette like OXT-Beyond's: a Run/Edit switch, a filter box, every control listed by name, and the shapes and paint tools beneath. It also comes in purple, orange, blue and graphite.
- **A Tools palette you can make your own**: its "..." button lays it out as a list, two columns or icons only, sets the text small, medium or large, and folds away the controls or the shapes and paint tools. Click a section's title to fold it too. A long palette scrolls with the mouse wheel on small screens. Your choices are remembered.
- **Choose your look**: Preferences > Appearance > Toolbar look offers Modern (five colours), Filled (the 7.4.2 style, four colours) and Classic (OXT Lite 7's icons and palette). A colour change shows at once; moving between Modern, Filled and Classic takes effect the next time OXTB7 starts.
- **SteamOS standalones**: Save as Standalone can now build for SteamOS (x64 and ARM64). The libraries SteamOS lacks travel with the app.
- **FreeBSD and Haiku**: the IDE and standalones are back, built with OpenSSL 3.5 and Curl 8 (Haiku R1/beta6 and FreeBSD 14 tested).
- **All engines in one download**: `OXTB7-runtimes.zip` holds every platform's standalone engines. Unzip it into your own `Runtime` folder (in My OXTB) to build for platforms your download did not include.
- **A bigger 7** in the app icon, so OXTB7 is easy to tell apart from OXT-Beyond.

### Fixed

- **Linux, dark desktops**: on a desktop set to dark (for example KDE Plasma with Breeze Dark), menu titles, toolbar labels and other IDE text were white on light grey windows. They are now dark on light windows. OXT Lite 7 had the same problem.
- **Linux, KDE**: the Tools palette could not be dragged under KDE Plasma. It now moves like any other window. OXT Lite 7 had the same problem.
- **Linux and other Unix systems, some locales**: the engine could crash at start-up (or fail any `shell()` call) after GTK reset the locale, because it kept a stale pointer to the system's text-encoding name. It now keeps its own copy and falls back to UTF-8 if the encoding is unknown.

### Compatibility

Your stacks, scripts and standalones behave as before; the look changes only the IDE. One change a script can see: on Linux, `the systemAppearance` now follows the theme the engine draws with. On a desktop that asks for dark while the engine's (GTK 2) theme is light, it gives "light" where 7.4.2 gave "dark". Windows and macOS are unchanged.

### Downloads

One ready-to-run IDE for each platform: unpack it and start `oxtb7` (on macOS, `oxtb7.app`). Windows 64-bit and 32-bit, macOS (Apple Silicon and Intel), Linux x86_64, x86, ARM64 and ARM, FreeBSD x86_64, Haiku x86_64, plus `OXTB7-runtimes.zip`. The macOS app is not signed or notarized: the first time, right-click it and choose Open.

## 7.4.2 (2026-12-13)

OXTB7 7.4.2 is the first release of OXTB7, the official OpenXTalk continuation of the LiveCode Community 7 engine and IDE. It is forked from OXT Lite 7 (7.4.1).

### Downloads

One ready-to-run IDE for each platform: unpack it and start `oxtb7` (on macOS, `oxtb7.app`).

- Windows 64-bit and 32-bit
- macOS (one app for Apple Silicon and Intel; macOS 10.15 or later, 11.0 on Apple Silicon)
- Linux x86_64, 32-bit x86, ARM64 and 32-bit ARM (armv7)

The macOS app is not signed or notarized: the first time, right-click it and choose Open.

### Security

- **OpenSSL 3.5.9** (long-term support) replaces OpenSSL 1.1.1, which has had no security fixes since 2023. It is used for secure connections, encrypt and decrypt, and the hash functions.
- **Curl 8.22.0** replaces Curl 7.88.
- Both are built from their official sources, checked against pinned SHA-256 checksums, by a workflow anyone can read.
- **Damaged pictures** (JPEG, GIF, BMP, XBM, XPM) that crashed or hung the engine, or read stray memory, are now refused.
- **Damaged stack files** that crashed the engine or used memory until it was killed are now refused as corrupted, or open with what they have.
- **Bidirectional text**: closing a directional isolate twice no longer reads outside the engine's memory.

### New look

OXTB7 is now its own program, in OXT-Beyond's style:

- Its own name, icon, splash screen and About box. The program file is `oxtb7`, and stacks and apps get OXTB7 icons.
- A new toolbar: grey line icons with orange accents that read well in light and dark mode and stay sharp at any screen scale. The buttons are spaced evenly, with a line between groups, and every label shows whole.
- The Tools palette is redrawn the same way. No tool moves.
- The menu titles are spaced evenly.
- Your OXT Lite 7 preferences carry over the first time you start OXTB7, and your "My OXTL" folder keeps working until you make a "My OXTB" one.

### Other fixes

- A tooltip opens just below the pointer instead of under it, on Windows, macOS and Linux.
- On Linux, the last letter of a label or menu title is no longer cut off on some screens.

### Compatibility

Stacks and scripts behave as they did in OXT Lite 7 and LiveCode 7. encrypt, decrypt, the cipherNames and the digests give exactly the same results as with OpenSSL 1.1.1 (checked on every platform). Differences:

- Secure sockets need TLS 1.2 or later and refuse SHA-1 signatures, as OpenSSL 3 does. A script that reaches an old server that only speaks TLS 1.0 or 1.1 gets a handshake error.
- A damaged picture or stack is refused where it crashed the engine before.
- Stacks keep the icons they had: only the IDE's own pictures changed, and no stack is re-saved.
- On macOS there is no Video Grabber external and no CEF browser (revBrowserOpenCef): both need parts of macOS that Apple removed, and LiveCode 8 and later left them out on macOS too. revBrowserOpen (WebKit), speech and revFontLoad work.

### Building

Every platform builds from a clean checkout with one script and current compilers (Visual Studio 2022, Xcode 16, GCC 13); see BUILDING.md. Every change is built and tested on every platform in CI.

### Thanks

OXTB7 builds on LiveCode Community 7.1.4 by LiveCode Ltd and its contributors, and on Tom Perry's OXT Lite 7. It is a community effort.

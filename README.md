# GI Macro Manager

A Windows macro manager built with **AutoHotkey v1**, **C# WinForms**, and **WebView2**.

GI Macro Manager provides a modern interface for organizing, importing, running, exporting, deleting, and reordering macro packages. Characters and macros are loaded dynamically from the catalog rather than being hard-coded into the engine.

## Features

- Modern WebView2 interface with dark and light themes
- Separate AutoHotkey process for each running macro
- Create, import, record, and visually edit advanced AutoHotkey macros without coding
- Configurable, conflict-checked gameplay hotkeys
- Startup: **Additional DLLs** allows adding and managing extra DLL files, which are loaded in the order shown in the list
- Optional 10–420 FPS limiter with presets and live connection status
- Optional Show FPS monitor powered by PresentMon
- Optional visual Auto Loot for Genshin Impact, with saved calibration and a configurable toggle hotkey
- Auto Loot and Auto Dialogue prefer an exact resolution, then the closest same-aspect calibration. For a new aspect ratio, the detectors try projected HUD positions based on the nearest saved reference. Use their setup windows to save the first reference or correct a layout that fails the visual test.
- Skip Dialogs mode and optional game launcher
- GitHub release checks with download and installation support
- System tray controls and Discord community access

## Requirements

### To run

- Windows 10 or Windows 11
- AutoHotkey **v1.1 Unicode**
- Microsoft Edge WebView2 Runtime

> AutoHotkey v2 scripts are not supported by the current import engine.

### To build from source

- .NET 8 SDK
- AutoHotkey **v1.1 Unicode**
- Microsoft Edge WebView2 Runtime
- Node.js for source validation
- Visual Studio 2022 with the **Desktop development with C++** workload and x64 tools

## Download

Prebuilt versions are published on the repository's [Releases page](https://github.com/3azf55/GI-Macro-Manager/releases).

After downloading a release:

1. Extract the archive.
2. Make sure AutoHotkey v1.1 is installed.
3. Run `GI Macro Manager.ahk`.

On the first launch, Macro Manager verifies that AutoHotkey v1.1 is available. A valid installation produces no message; a missing installation produces one warning with the official download link.

## Build from Source

```bat
scripts\build-and-stage.cmd
```

The build script compiles the native x64 FPS component from source, packages the pinned PresentMon console binary and its notices, then publishes the WebView2 host.

For a portable MSVC installation, set `MSVC_PORTABLE_ROOT` or put the absolute path of the folder containing `setup_x64.bat` in `scripts\msvc-root.local.txt`. The environment variable takes precedence. The local file stays out of Git and the runtime package.

The completed runtime package is created in `dist\`. Start it with:

```text
dist\GI Macro Manager.ahk
```

The window close action keeps the UI host resident for Show FPS and F11. Before
rebuilding or replacing `dist`, choose **Exit** from the Macro Manager tray menu
so `UMM.UI.exe`, WebView2, PresentMon, and the AutoHotkey engine release their
runtime files.

Validate the source before submitting changes:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File .\scripts\validate-source.ps1 -RequireNode
```

## Auto Loot (experimental)

Open **Dashboard > Auto Loot > Visual calibration**. This diagnostic window sends no keyboard/mouse input. Opening it disables automatic pickup. The saved saturation detector is shared with Auto Loot; an existing, working F/icon-box calibration can be reused.

### Automatic pickup

1. Save and validate the detector below, then close the visual calibration window and any macro editor.
2. Click **Enable Auto Loot** on Dashboard or press **F6**. Change the shortcut under **Hotkeys > Auto Loot**. F10 remains Combo and F11 remains Interface. On upgrade, if F6 is already assigned, Auto Loot gets an available fallback without replacing your existing assignment.
3. Return to foreground Genshin Impact. The status shows **Armed** while waiting and **FASTLOOT active** when the detector confirms a colored resource icon. Auto Loot responds to a confirmed detection immediately: hold F for 15 ms, release F, immediately hold F for another 15 ms, then release it. It waits 785 ms after those presses before repeating while the detector remains enabled and resource observations remain valid.
4. Press the same shortcut again to disable. Auto Loot starts **off** on every engine launch; only its hotkey and calibration are saved.

The source is preserved at `Assets/macros/FASTLOOT.amc`; its key code 9 maps to F in USB HID. For detector-driven playback, the original leading 785 ms wait is moved between cycles, so the first F-down has no intentional delay after confirmation. The two holds still take 15 ms each; consecutive cycles retain an 815 ms nominal cadence (15 + 15 + 785). Playback uses cancellable asynchronous waits independently of the 20 ms detector timer; Windows scheduling and capture work can increase actual delays. Disabling Auto Loot or losing a valid match cancels the pending wait/press and releases owned F. Every press also checks the foreground game, layout, blockers and a detector observation no older than 150 ms. Re-enabling/reacquiring starts immediately with a fresh confirmed match. Confirmation still requires two consistent detector frames; the 20 ms scan interval and Windows scheduling can affect detection latency. Only one playback generation can run at a time.

Input is restricted to foreground `GenshinImpact.exe` / `YuanShen.exe`, regardless of the general Hotkeys scope. It pauses on focus loss, while another managed macro runs, while the macro editor/recorder or visual preview is open, or while F/modifier keys are physically held. Lost/stale visual results cancel input. The C# host owns visual detection, playback and cancellation. AHK owns the toggle, hotkey and enabled-state epoch. A small Windows keyboard hook observes only physical F transitions, ignoring injected events. If the user takes over F during a synthetic hold, cleanup hands the key back without injecting an up against their physical hold. Scanning resumes with new observations when the blocking condition clears. Use **Test in game** to check the projected search region after a layout change.

This feature uses screen capture and simulated input, with no game-memory reads or DLL injection. Its keyboard hook tracks physical F ownership only; it does not hook the game. This implementation does not establish immunity from game enforcement. The color heuristic can still mistake a colored action icon for a resource; test negative scenes before enabling pickup. Actual input delivery and timing need verification in the Windows game session.

### One-time geometry calibration

1. Keep the existing search region if it covers every list position for one, two and three options. Otherwise use **Select region (3s)** and switch to foreground Genshin before the countdown ends. On the screenshot, select a narrow region containing the prompt and adjacent icon with enough vertical travel (max 640 × 320 pixels).
2. When upgrading from the point/color modes, click **Reset reference (3s)** and switch to the game with an interaction visible. This retains the search region but resets the old detector and session samples after confirmation. No list of resource colors is needed.
3. Click **1. Select F box**, then drag a small rectangle around the black F letter and some white margin inside its keycap. Exclude the arrow and scenery. A uniformly white patch is rejected; the detector needs both light and dark geometry.
4. Click **2. Select icon box**, then drag a tight rectangle inside the adjacent icon area, to the right of F. Include the icon and a small amount of its dark backdrop; exclude the gold frame, item count, and text. Leave a little surrounding background inside the larger search region for comparison. Each box must be 6–128 pixels wide/high. The boxes must not overlap.
5. Click **3. Save detector**. Geometry and the F light/dark mask are saved. Use **Recalibrate** if **Test in game** fails to recognize the prompt on a different layout.

### Detection and validation

The detector first locates the saved light/dark F pattern vertically, independently of the icon's color. The icon box moves with it. It estimates local background from a narrow ring outside the icon box and considers pixels that are brighter and sufficiently different from that background. Among those foreground candidates, it measures HSV saturation/chroma. This is a visual heuristic, not reliable semantic segmentation of the icon.

**Min colored %** defaults to **25**: at least 25% of foreground candidates must be colored. A separate minimum of 8% of the entire icon box prevents a few colored specks from triggering. The display reports both percentages, the vertical shift and scan time. Green boxes show the located prompt/icon even when the icon is rejected; no boxes means F was not located. Lowering the percentage can increase false positives.

Use **Capture RESOURCE (3s)** for fresh samples of several resource types and list lengths. Use **Capture OTHER / EMPTY (3s)** for NPCs, doors, white action icons and empty scenes. Each button captures after a three-second delay while `GenshinImpact.exe` or `YuanShen.exe` is foreground. Calibration images are excluded from validation. The summary reports matched resources, missed resources, rejected negatives and false matches. Tuning re-scores existing samples; collect new scenes afterward for an independent check.

**Start live preview** and switch to the game. The status overlay confirms a colored-icon match after two consecutive scans at a consistent vertical offset. Return to this window to stop. Scanning pauses outside foreground Genshin and stops entirely when this window closes. The nominal 20 ms timer is approximate; capture cost affects actual frequency. Display refresh is limited to about 10 updates/second and inactive checks to 250 ms. No CPU/FPS impact guarantee is made.

Saved profiles live in `%LOCALAPPDATA%\MacroManager\loot-preview-calibration-profiles.json` and `dialogue-calibration-profiles.json`. The older single-calibration JSON files remain readable and are updated when a new profile is saved. Full-screen setup captures are temporary.

Dark or desaturated resources can be missed, and a non-resource interaction with a colorful icon can match. Strong background gradients, overlays, text or frame colors inside the selected box may contaminate the estimate. Keep the icon box tight and compare negative scenes. Use borderless/windowed mode if exclusive fullscreen capture is black or stale. When the aspect ratio changes, Auto Loot first projects its search column relative to the client center. Auto Dialogue first projects its indicator area relative to the nearest edge. Both try alternative projected positions and preserve the reference shape. A HUD scale or position outside the search candidates may need a manual profile. Keep other macros idle during data collection.

## Interface Hotkey

The default **Interface** shortcut is **F11**. It opens the existing manager window above the game. Change it from **Hotkeys > Interface**; **Reset defaults** restores F11 together with the other default shortcuts.

Updating preserves saved hotkeys. If your installation still uses Insert, change **Interface** to **F11** on the Hotkeys page. If F11 is already assigned to another action or custom macro, resolve that conflict first.

## Macro Packages

Macro packages are stored under:

```text
Macros\User\<Character>\<Macro>\
```

A typical package contains `manifest.ini` and `source.ahk`. Catalog information, script paths, tags, and display order are stored in `Macros\registry.ini`.

Macros for one character may share a display name when their description or tags differ. The catalog rejects only an identical name, description, and tag combination.

See [Macro Packages](docs/MACRO_PACKAGES.md) for the package format and import behavior.

## Character Catalog

Character availability is controlled by the developer rather than runtime UI controls. Add one line to `Assets/characters.txt` using:

```text
Character name|Portrait filename|Taskbar icon filename
```

The corresponding portrait and icon must already exist under `Assets/portraits` and `Assets/icons`. Every valid entry appears automatically after Macro Manager restarts; users cannot add or remove character cards from the interface.

## Project Structure

```text
.
├── GI Macro Manager.ahk
├── UIHost/
├── FpsUnlocker/
├── PresentMon/
├── Macros/
├── Assets/
├── scripts/
└── docs/
```

For a technical overview, see [Architecture](docs/ARCHITECTURE.md).

## Security

Imported AutoHotkey files are executable scripts. Macro Manager requests Administrator permission at startup, so imported macros inherit elevated access. Only import scripts from sources you trust and review their contents before running them.

The optional FPS limiter loads a native component into the game process and writes the selected frame-rate target in memory. It is disabled on the first launch and remembers later user changes, may stop working after game updates, and must not be treated as risk-free or officially supported by the game publisher.

Show FPS is a separate read-only feature. It starts the bundled PresentMon collector only while enabled and the game is running, then displays measured presentation FPS over a focused windowed or borderless game. It does not require the FPS limiter to be enabled. Exclusive fullscreen can prevent a separate WinForms overlay from being visible.

The engine performs one guarded UAC relaunch so it can interact consistently with games running at elevated integrity. If elevation is denied or still unavailable after the guarded restart, Macro Manager exits instead of relaunching repeatedly.

Read the full [Security Policy](SECURITY.md).

## Contributing

Contributions and bug reports are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before submitting changes. Pull requests are validated automatically by GitHub Actions.

## Credits

Macro timing references are listed in [Macro Timing Credits](docs/MACRO_CREDITS.md).

The FPS limiter is adapted from [PowerPaimon](https://github.com/catteol/PowerPaimon) at commit `09eddc6393714900cca0fb55bb83cb490acf09b8`. Its MIT license is preserved under `FpsUnlocker/LICENSE-UPSTREAM.txt`.

FPS measurement uses the official [PresentMon](https://github.com/GameTechDev/PresentMon) 2.5.1 x64 console build. Its MIT license and third-party notices are preserved under `PresentMon/` and copied beside the packaged executable.

## Community

- GitHub: https://github.com/3azf55/GI-Macro-Manager
- Discord: https://discord.gg/cm3jkdkWAp

## License

The original source code of GI Macro Manager is licensed under the [MIT License](LICENSE).

Third-party fonts, libraries, images, sounds, macro timing references, and other external assets remain subject to their respective licenses and ownership. See [Third-Party Notices](THIRD_PARTY_NOTICES.md) and [Macro Timing Credits](docs/MACRO_CREDITS.md).

### Window size and display scaling

The UI uses Windows PerMonitorV2 scaling with WebView browser zoom fixed at 100%; keyboard/wheel and pinch zoom are disabled. Window placement now stores physical dimensions together with their DPI and monitor name, preserving equivalent logical dimensions on another display. Saved placements from older versions have their ambiguous size reset once to the default 1120 × 720 logical pixels, while retaining their position and maximized state where possible. The readable minimum is 920 × 600 logical pixels, capped by the monitor working area. A window that cannot fit is maximized to available space; genuinely small displays keep responsive layouts. DPI/display changes re-fit the window after WinForms finishes scaling.

See `UPDATE-DPI-AR.md` for update and Windows verification steps.

# Engineering handoff

## 0.24.5 · Alt+Tab

`switcher.lua` keeps the non-consuming release binding and adds a paired global shortcut on Alt. `Switcher.qml` clears the selection before dispatching focus so either signal can finish once. A modifier-only chord gets a 180 ms fallback. Keep the independent cancellation timer for abandoned holds. Changes to the generated Lua must still match existing managed blocks exactly on upgrade and removal. See [release and recovery](release.md) and [switcher tests](testing.md). Keep user shortcuts outside the managed block.

## 0.24.4 · Workspace layouts

Leave Keep workspace layout selected to preserve the existing setup. If the user opts into floating and has no numbered overrides, `plan_layout()` runs Omarchy's own default layout helper with a private XDG state directory. Validate its output against the installed Omarchy API before changing the supported version. The helper also requests a reload and sends a notification. Keep it behind explicit Apply.

`live.json` stores the original files in `modes` and the complete intended result in `floating`. Publish numbered files before the default. On restore, reverse that order and preserve later edits. The `restoreLayouts` marker lets recovery finish after the other desktop settings are already restored. See [tests](testing.md) and [recovery before removal](release.md#recovery).

## 0.24.3 · Activation recovery

`enable()` in `cove.py` records `activation.target` and the layout choice in private `live.json` before applying desktop changes. `change()` saves the previous preferences and a digest of the intended write, then commits the active record in one replacement. Never treat a pending record as an unused installation.

`recover_activation()` runs under the same lock as setup. It checks which changes are present, uses the managed block and shell ownership checks, and removes the pending record last. Keep the bar and Dock restoration independent of a working shell. To add a setting, record its intended state before writing it and test both sides of that write in `tests/test_system.py`. See [terminal recovery and removal](release.md#recovery).

## 0.24.1

In 0.24.2, `ui/NotificationCenter.qml` expands folded stacks before attempting any action. Only single or expanded cards resolve a destination. Dismiss, Show Less and diagnosis have independent buttons. Run `qmltestrunner -input tests/tst_notifications.qml` in the offscreen environment from `tests/check.sh`. Resolve the selected identity again through `NoticeModel.js` before using `NoticeTargets.js`. Never execute arbitrary history commands. The native notification picker remains available for sender-specific actions.

Use `ui/Picker.qml` for string-list settings. Bind the existing preferences object and keep writes in the owning page's activation handler. `Dock.qml` puts counts inside the transformed artwork. Keep hit testing on the original slot.

`cove.py` installs Arc clips alongside the corresponding stills and upgrades known palettes. Omarchy owns playback, authentication and the sign-in screen. For an independent lock color, set a personal [lock] text color in shell.toml. See [the guide](guide.md#wallpaper-and-lock-screen) for precedence and [recovery](release.md#recovery) for restoration before uninstall.

Run `bash tests/check.sh`, then `bash tests/dock-smoke.sh --context` and `bash tests/dock-smoke.sh --lock`. The latter renders the installed LockView in headless Sway with simulated rounding and no authentication service. Review both captures under dist.

## 0.24 status row

Keep the native Omarchy bar as the host. `cove.py` packs only recognized status widgets into contiguous Cove slots. Unpack those slots before comparing external edits, generating the settings list or restoring the bar. Leave unrelated plugins in their registered slots. `Cove.qml` chooses the section host directly from the settings object to prevent a second transient owner detaching all tray delegates. Keep the section mounted and clipped while collapsed.

`StatusBar.qml` reads only Cove's own service. `Switcher.qml` owns the shared Dashboard and expires missed Alt releases. `KeyboardMenu.qml` asks the installed XKB compiler for a map when opened. It never observes typed text. Keep fake devices and a disconnected network in the test. Run `bash tests/dock-smoke.sh --icons --status`, then `--icons` and `--service` separately. The test image uses synthetic usage and two layouts. Never copy a live screenshot into a release.

`ui/NoticeModel.js` validates the crash action and checks for title collisions before the service calls Omarchy's built-in dismiss IPC. The shell retains its own history limits. Disable collection with **Keep crash banners on screen**. See [the guide](guide.md) for user controls and [recovery](release.md#recovery) for restoration and uninstall.

## Local Blood build

Follow [the native build and test guide](blood.md) for the current helper boundary, test fixtures and measurements. Keep the executable in the staged build. Only the staged copy of ui/Backend.js selects Blood. Run the existing portable tests and the native suite before changing shared data formats. Keep the same nonblocking settings lock and test lock contention across both implementations.

## 0.23.2 Demo capture

Follow [the test report](testing.md) for the isolated gallery. tools/Showcase.qml exports real QML layers and button positions. tools/record.py uses those positions on the two timelines. Change sample device data in tests/showcase.sh only. Keep the gallery disconnected from real services. The README and marketplace share preview.gif, cut from media/cove-instrumental.mp4. The gallery keeps its silent desktop study in dist/gallery/ so it cannot overwrite the edited reel.

## 0.23.2 Responsiveness

Use `bash tests/settings-bench.sh` for repeated navigation, or pass an extracted runtime folder to measure another build. Run one at a time. Follow [Settings ownership](live.md#settings-ownership) before retaining a view. Keep the primary wallpaper at full resolution and bind Settings previews to prefs.preview. The dark General capture exercises About and Back. Test keyboard and pointer history separately.

## 0.23 System Settings

Use [Settings ownership](live.md#settings-ownership) and [the page map](settings.md). Keep a single sidebar owner for each detail page. Adding a local editor should never add a second sidebar entry. Exercise the fake DNS write and all detail links and Back navigation with `bash tests/check.sh`. Compare the staged General view and compact picker before updating baselines. Recovery and removal steps are in [release.md](release.md#recovery).

See [live mode](live.md) for current ownership and recovery. Confirm the workspace, application and settings instances, the cove global shortcuts and the absence of the cove-today layer after upgrading. The demo captures below are historical.

## 0.22 System Settings

Start with [the settings guide](settings.md), [ownership notes](live.md) and [test coverage](testing.md). The launchers, desktop, app preferences and shell use different ownership models. Preserve existing settings IDs. The native command adapter and optional read-only MCP adapter are separate. Never run mutation tests on a real desktop.

## 0.22 Activity and Dock previews

Read the Activity section in live.md. Keep the shelf per widget and in memory. Use the private Wayland clipboard only in tests. Recheck two successive Dock targets and Escape with a real nested grab. Use `bash tests/check.sh` for the portable UI and settings suite, then the private compositor checks in testing.md. Always check new runtime files against the packaging allowlist. Keep manual and Git updates separate.

## 0.21 Control Center

See live.md for popup lifetime, audio ownership and recovery. Keep the drawer and panel tests isolated. Use tests/hyprland-smoke.sh for actual blur and Escape, tests/dock-smoke.sh --mixer for a private PipeWire server, and --icons for interrupted transitions. No test should direct playback or pointer commands at the active session. Check the older runtime digest before each local update.

## 0.20.1 status row

Keep one leading drawer per configured status row, independent of the settings and IPC owner. See live.md for routing. Move a widget between two unpinned apps in System Settings → Menu Bar to check drawer ordering. Run `bash tests/dock-smoke.sh --icons --capture` for the installed host with staged clients and `bash tests/check.sh` for migration, editor and rollback checks. Follow release.md for recovery and uninstall. Avoid global shell styling and editing third-party widget files.

## 0.20 local beta

Read the 0.20 section of live.md. Run tests/check.sh and tests/dock-smoke.sh --icons in the isolated lab. Test glass with tests/hyprland-smoke.sh. Do not infer compositor blur from the offscreen preview. Use a single managed GLASS_RULE, generated from the same source in the lab. Keep device placement gates, tray actions and native plugin objects intact. The saved ID list must never become a source of executable widgets. See release.md for transfer, rollback and removal.

## 0.19 local beta

Start with docs/roadmap.md for the evidence and gaps. Run bash tests/release.sh on a supported test host. The nested compositor checks require a render node. Keep both live desktop inputs and the user bus out of the test lab. CaptureState.qml depends on the native WatchedFile helper. tests/privacy-smoke.sh simulates sharing and recorder status and uses the private pointer to hold Undo. tests/service-smoke.sh exercises live catalog switching. Extend all i18n JSON files together. For a new manual update, add the verified previous runtime tree fingerprint to tools/manage.py and test interrupted migration with a private HOME. Never commit snapshots or device data.

### Existing integration

Start with [the setup and recovery guide](release.md), [beta tests](testing.md) and [ownership map](live.md). Preserve the ID vahid.cove. The beta is prepared locally. Do not initialize a repository, publish, push, install or change a running desktop without authorization.

- Welcome.qml runs in its own Quickshell process. Keep it at the root beside cove.py so the QML URL resolver can reach the helper and media. Cove.qml launches it from the unconfigured bar widget. Studio.qml exposes the return path. On startup it only calls doctor. Only activate and deactivate change the desktop. Test with `bash tests/dock-smoke.sh --welcome`.
- tools/manage.py selects only the runtime allowlist in tools/package.py. Include new runtime files there and list development files under SOURCE. Validate both archives twice. Keep staged images and attribution notices together. Artwork provenance and regeneration instructions live in [artwork.md](artwork.md).
- Dock.qml owns the shared wave center and spread. Hit slots stay fixed. After release the 60 ms timer arms the menu. Hyprland owns keyboard and pointer input through its grab. Keep the layer keyboard mode at None throughout a Hyprland session. Run `bash tests/hyprland-smoke.sh` as well as the Sway checks. FileStack handles the separate confirmation. Test focus on real Hyprland before broad release. Never connect the virtual pointer to an existing compositor.
- ui/NotificationCenter.qml remembers one batch for six seconds. Cove.qml persists the dismissal IDs only. Native notification history is never modified. The new settings page animation respects the reduced motion preference.
- Gallery entry point tools/Showcase.qml uses an isolated shell and staged bar. Recreate stills and video with tests/dock-smoke.sh as described in testing.md. Review the rendered result against the Golden Gate reference. No Apple screenshots are shipped.

Older entries below record previous test sessions. Use the current release guide for installation and recovery.

## 0.13.3 Trash navigation

Folio 0.8.7 opened Home when given `trash:///`. Its native Trash view opens when given the XDG Trash files path. Verify both Dock buttons with `bash tests/dock-smoke.sh --context` and handler selection with `./tests/check.sh`. In a private Sway session with a disposable home, isolated filesystem and separate D-Bus, the actual Files window showed Trash on first open, with 56 test items and after emptying. Keep file manager captures out of the archive.

## 0.13.2 Dock actions

Run `bash tests/dock-smoke.sh --context --capture` for the real Dock QML with a virtual pointer on isolated Sway, synthetic clients, an example desktop action and fake GIO and Hyprland commands. Check folder popup geometry against the [Golden Gate desktop](https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/) and compare the shelf pixels before and after each popup. Real app shutdown policies and Hyprland focus grabs still need manual verification with expendable windows. Never test permanent deletion against the user's session. See [Dock ordering and menus](live.md#dock-ordering-and-menus) for ownership, new settings and recovery.

## 0.13.1 font isolation

See [font recovery](live.md#font-recovery). Keep common shell styles read-only. Run `./tests/check.sh` for the synthetic cache conflict, explicit repair, rollback and opt-out cases. Run `bash tests/dock-smoke.sh --service` to check the shared font and `bash tests/dock-smoke.sh --menu` to render both native menu palettes. Never create a broken cache in a live home.

An offline Sway session with disposable profiles reproduced missing labels in T3 Code and Turnstone with a copied stale index. Explicit repair restored the sign-in and language screens. Chromium and Electron 39 and 43 sample pages rendered consistently. These manual comparisons cover startup rendering on this host. They do not establish which process wrote the index or rule out unrelated rendering failures.

## 0.13 local build

The target remains Golden Gate. See docs/live.md for component ownership, optional data providers and fallback behavior. Keep Customize schema choices in studio.py synchronized with Studio.qml. Menu integration is optional and degrades to the existing window list. The service smoke run enables widget samples, desktop files and a mock display. New Settings captures cover all seven Customize tabs and Diagnostics. tests/visual.py compares rendered Settings pages with the local baselines. Use ./tests/check.sh for regression checks and review captures before updating baselines with --capture. Staged device diagnostics in the fake home will report compatibility gaps by design.

The isolated test set covers Python adapters, fake launcher handoff, shortcut conflicts, undo, local calendars, notification privacy, configuration round-trips, lock visibility and Dock hover teardown. Keep hardware interactions, real stage grouping, D-Bus exporters, recording, live screen capture, lock recovery, high-refresh pacing and cross-monitor focus on the manual checklist. The 0.8 test commands below still apply.

## 0.8 candidate

Start with README, docs/live.md and docs/release.md. Current local target is Omarchy 4.6.1 and Hyprland 0.57.2. The new adapter can recognize a 0.7.1 activation and upgrade it without erasing the original restore snapshot. Never install a preview or run the upgrade against a live desktop without authorization.

Run from the checkout using these isolated commands.

~~~bash
./tests/check.sh --capture
bash tests/dock-smoke.sh --capture
bash tests/dock-smoke.sh --windows
bash tests/dock-smoke.sh --bar --capture
bash tests/dock-smoke.sh --actions
bash tests/dock-smoke.sh --multi
bash tests/dock-smoke.sh --launcher --capture
bash tests/dock-smoke.sh --overview --capture
bash tests/dock-smoke.sh --service --capture
bash tests/dock-smoke.sh --menu --capture
python3 -B tools/package.py
~~~

The additional smoke modes share the temporary Sway setup in dock-smoke.sh. Do not source the helper scripts directly. The menu mode loads the installed Omarchy menu untouched and applies the Cove radius while retaining Omarchy typography. The service mode renders the actual Switcher, Widgets, Apps, overview and ControlCenter in a disconnected shell with dummy pins. The windows mode injects sample clients into the real Dock to check current and all scopes, the second-window focus address, pinned launchers, hidden tray clients, minimized Settings and per-workspace storage. The regular pointer run checks right-click geometry, drag order, persistence, unpin and Undo. Launcher mode drags from a grid containing only dummy launchers, opens Downloads and resizes the Dock with the virtual pointer. Overview mode checks the move intent on drop and confirms a normal click focuses the correct mock window. Keep these tests free of user IPC. Run tests after changes to either QML or the Python adapter.

The bar test renders the installed Omarchy bar under headless Sway. A temporary copy of its workspace widget has a simulated monitor and a logging focus dispatcher. Login-shell commands go to a stub. Rapidly clicking the active shape and another workspace should produce two calls each, no background change and identical strip captures at each of the three fills. The test also checks refresh IPC and the empty bar's own double-click. See docs/captures/workspace-bar.png. A live compositor and real window rearrangement are outside this test.

The actions test clicks the actual Settings window, verifies two zoom dispatches and one minimize request against a simulated client, checks the six Control Center shortcuts with fake commands, and tests Trash by calling the drop handler on a disposable file. It clicks cancel and confirm, checks real GIO Trash metadata and recovers the sample bytes. The multi test uses two virtual Sway outputs at 100% and 125% with simulated workspaces and removes the second output. The Lua gesture test runs the callback against a stub. Physical gestures and Hyprland focus-grab timing still need a user check.

The approved 0.7.1 to 0.8.0 upgrade preserved pins and the Omarchy menu binding. A plugin reload alone left old QML cached. A normal Omarchy shell restart loaded both IPC targets, Downloads and Trash. The plugin registry reports active for full bar replacements only. For a widget check enabled, IPC targets and visible layers.

Compare docs/captures/native-light.png and native-dark.png with the Golden Gate desktop reference. The native menu preserves Omarchy’s row sizing, entries and navigation. The smaller mock desktop renders are design aids only. Device values, window states and unavailable services in test captures are simulated. Hardware blur, actual Hyprland maximize/minimize, screen recording, Trash drops, multi-monitor motion, overview capture, gesture recognition and lock recovery still require a separately approved live test. On a device test, keep a draft Settings change, minimize it using yellow, reopen from the Dock, zoom twice with green and confirm the draft survives. Open two windows on Desktop 1 and another on Desktop 2, then test both scope options, with one window minimized. Check an existing tray app remains reachable.

## 0.7.1 Dock fixes

Run `./tests/check.sh` for gestures, both orientations, cancellation, indicator migration and restore. Run `bash tests/dock-smoke.sh --capture` for real Dock.qml rendering on a disposable headless Sway compositor with a virtual pointer, dummy desktop entries, fake commands, Quickshell and grim. See live.md for persistence and recovery. The smoke test checks that menu opening and dismissal never change the surface height, a drag never launches the app, and the launcher and Apps order survive a restart.

## 0.7 status and wallpaper work

Read live.md for the current owners, settings, stock fallback and recovery. Use ./tests/check.sh --capture for isolated renders. The script runs tests/settings-smoke.sh in its fake home with a sample current link, personal images, a disconnected system bus and shell doubles. Review captures/library.png, controls.png, status.png, desktop.png and midnight.png. The desktop preview starts with the Arc pair. Check the activation and restore path in tests/test_system.py before altering layout flags, WALLS, or shortcuts. The installed plugin has not been upgraded by this pass.

<details>
<summary>Archived design lab notes from before the first installation</summary>

This historical record predates deployment. Use the current release, live and testing guides for all commands and compatibility decisions.

## Original design lab handoff

The following is historical context from the preview milestone. Use live.md for current ownership and behavior.

## Current state

Cove has an interactive preview and a validated bar entry. Nothing is installed. There is no Git remote or running Cove service. No live settings changed. Third-party screenshots stay outside the project.

| File | Ownership and data flow |
| --- | --- |
| `Preview.qml` | Opens a standalone Qt window. Escape quits only this process. |
| `Cove.qml`, `manifest.json`, `i18n/en.json` | Omarchy v1 widget. A left press opens a lazy Quickshell FloatingWindow and another press unloads it. The launcher passes the shell motion duration. Standalone motion defaults to zero unless launched with `-- --motion`. The launcher uses Omarchy translations. The shared UI uses English Qt translation strings. |
| `ui/Desktop.qml`, `ui/Preferences.qml` | Each window owns one in-memory model, a bounded navigation history, the mock bar and dock, and a widget loader. No processes, IPC or file writes. |
| `ui/Spaces.qml`, `ui/MissionControl.qml` | Spaces owns the ordered wallpaper list and indices for the active desktop and Settings window. The overview reparents the rendered Settings surface while dragging it. The model has no Hyprland handles. |
| `ui/Settings.qml`, `Appearance.qml`, `Pointer.qml`, `DesktopOptions.qml` | The window loads one page at a time. Controls update model properties. Appearance affects the preview, including search selection, the dock folder and the settings scrollbar. Pointer input affects only the test area. |
| `tests/check.sh`, `tests/tst_preview.qml`, `tests/capture.qml` | Offscreen regression tests and review captures. Run from the project root using the README commands. The real Omarchy CLI is used only for validation and offscreen inspection. |
| `cove.py` | Experimental one-shot helper. Only the read path has been executed successfully. Treat all mutations as untested. |
| `themes/cove-{light,dark}/colors.toml` | Original draft palettes. No packaged backgrounds in those directories yet. Contrast, generation and theme switching need testing. |
| `assets/{gold,lake,coast}.png` | Original ImageGen results, each 1672 × 941. Below the theme preview tool's 1920 × 1080 minimum. Obtain higher-resolution originals before release. See artwork.md. |

For a safe customization, change the first entry in `backgrounds` in `ui/Spaces.qml` to 1 for Lake or 2 for Coast. Change `dockSize` in `ui/Preferences.qml` within 0–1 to adjust the initial size. Reopen the preview to see the result. Keep any future machine adapter outside the shared preview model.


## Development machine observed

Omarchy 4.6.1-1, Quickshell 0.3.2, Hyprland 0.57.2 with Lua configuration. Qt tools are under /usr/lib/qt6/bin. The user has a heavily customized top bar, pinned dock apps, multilingual keyboard settings and an OmaSettings import at the end of hyprland.lua. Never replace those files wholesale. Re-read current settings before making decisions. Avoid shipping personal settings in fixtures.

Safe read-only checks from this directory:

```sh
omarchy version
qs --version
hyprctl version
python3 cove.py read
```

The last command reads ten options via hyprctl. On this machine mouse and touchpad natural scrolling were both off. Scroll factors were 1.0 and 0.4 respectively. These are observations, not defaults. Sensitivity is shared unless per-device support is implemented. Do not poll these commands.

## Next work

1. Prioritize a compositor adapter for dynamic Spaces. Inventory active monitors, populated workspaces and windows through read-only APIs first. Keep stable identities across reordering and monitor changes. The stock `omarchy.workspaces` widget belongs to the recoverable layout. Hiding it alone does not implement Spaces. Exercise migrations and restoration with a simulated compositor before any live change.
2. Keep the preview isolated. Next, test the Python adapter with command doubles and a disposable home. Design explicit apply and restore for each supported section before connecting machine changes. See the [audit](audit.md) for preview limitations.
3. Implement the desktop incrementally in the same plugin. Evaluate the standard bar widget with a reversible layout against a full bar if necessary. Keep existing panel and widget contracts. Build original icons, a dock with actual pinned and running apps, focus/launch behavior, and optional desktop widgets. Avoid duplicate stock and custom docks. Check fullscreen, session lock, hot reload and monitor removal. A global app menu needs app support. Do not simulate unsupported commands with decorative labels.
4. Model supported settings by scope. Persist validated plugin preferences outside the installed plugin folder. Wire the glass slider, themes, wallpaper and system settings only after testing rollback. Inventory GTK, Qt and application-specific limitations for scrollbar and icon parity.
5. Run the visual audit in DESIGN.md after each surface. Measure idle CPU, memory, process count and frame time against unmodified Omarchy. Soak-test repeated opening, closing, toggling, reloading and restoring. Keep results and failures in the project.
6. Write installation, update, user settings, customization, recovery, removal and contributor guides. Include examples for an Omarchy agent. Review artwork provenance and licensing before sharing.

## Helper safety review before wiring

`cove.py` currently uses a lock, atomic file replacement, snapshots, a bounded Lua generator and conflict checks. These are preliminary mechanisms. Do not execute mutable commands on the live machine yet.

- Test with temporary files and stubbed commands. Cover malformed settings, malicious strings, symlinks, missing config, existing unmanaged edits, partial failure, timeouts, concurrent writes, repeated apply and restore. Stub both `omarchy` and `hyprctl`. A temporary HOME does not disconnect IPC.
- Inspect `shell_change`. The prototype rewrites the bar layout and switches stock dock visibility off. It cannot yet draw the replacement dock. Handle plugins in the tray, unavailable widgets, external layout edits and restoration even if Cove is disabled or removed. Preserve unrelated data.
- Inspect `input_change`. It appends a marked block to ~/.config/hypr/hyprland.lua and calls a config-only reload. Verify generated Lua in isolation first. Check for configuration errors and confirm the exact options applied. Support per-section undo, protect existing user edits and make crash recovery reliable between config and state writes.
- Inspect `appearance`. Test theme name collisions, backup/restore of original wallpaper paths, external changes, command failure, stale theme files, interrupted writes and cleanup of owned files. Ensure theme switching cannot silently clobber user assets. No system-wide installation.
- Files currently referenced include ~/.config/omarchy/cove.json, ~/.config/omarchy/shell.json, ~/.config/omarchy/themes/cove-*, ~/.config/hypr/hyprland.lua and ~/.local/state/omarchy/cove/. No plugin-specific files were installed there.
- Use fixed argument arrays with Quickshell Process. Validate values before saving or rendering. Render untrusted labels as Text.PlainText. Bound input sizes, localize strings and respect Style.duration. Load heavy components on demand. Prefer event-driven updates.

## Omarchy integration checks

Read the installed plugin skill and host APIs under /usr/share/omarchy/shell, particularly Ui/BarWidget.qml, Ui/PluginBarApi.qml, services/PluginShellApi.qml and plugins/bar/README.md. Use these as contracts. Do not modify packaged files.

Run `./tests/check.sh --capture` to check the launcher and regenerate the gallery. The test script disconnects display and compositor variables and supplies a fake hyprctl to select the offscreen renderer. For theme checks, stage each palette in a temporary directory with copies of the original images in backgrounds/. Use `omarchy agent look theme <staged-directory>`. Test actual installation and rollback only in an isolated session or with explicit user approval.

</details>

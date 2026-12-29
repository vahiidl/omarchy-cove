# Beta test report

See the [local Blood build](blood.md) for the helper comparisons and time to populated Settings pages.

## 0.24.5 · Alt+Tab

Run `bash tests/hyprland-smoke.sh --switch` on a test host with a render node. The lab starts a private Hyprland compositor inside headless Sway. Two temporary Foot windows receive synthetic chords. The test checks focus, both overlay layers, Alt+Escape, repeated Tab, reverse order, both Alt keys and a modifier without a separate key event. It then removes the original release binding inside the lab and repeats the checks.

## 0.24.4 · Workspace layouts

Run `python3 -B tests/test_system.py` in the isolated environment from `tests/check.sh`. The workspace tests stop setup after each numbered file and the default, interrupt restoration, introduce a later edit and simulate an incomplete removal. They also check recovery with no previous default and an older record missing the file list.

## 0.24.3 · Interrupted setup

The desktop tests use a disposable home and fake desktop commands. A child process exits immediately after each selected write, skipping in-memory cleanup. Recovery runs in the parent and checks preferences, shell settings, the Hyprland block, theme, wallpaper and workspace layouts. The suite also interrupts recovery itself and checks that subsequent user changes survive. Run `bash tests/check.sh` for the full suite. These tests do not simulate a power outage or a filesystem failure.

## 0.23 Settings checks

Run `bash tests/check.sh` from the project root. Qt tests cover the sidebar, search ranking, compact order, history, draft comparison, accents and close confirmation at 100% and 125%. The isolated Quickshell lab opens every detail page, verifies its title and sidebar selection, checks Back and Menu Bar scroll restoration and simulates a DNS change during blocked navigation. It switches a fake wireless radio on and off and requests a window close while a draft is pending. The visual test verifies that all six wallpaper tiles load and compares the large preview to the expected artwork after every selection. Device commands, the hostname and the General preview use fixtures. Activity Monitor can show actual host usage and must stay private. Use `--capture` to review the images locally.

Run `bash tests/settings-bench.sh` for repeated navigation in a disposable Quickshell window. The optional argument is an extracted runtime directory. The script uses sample data, software rendering and 150 ms motion. It discards five warm-up passes and measures 20 visits per page. Compare sequential runs on the same machine. The next swapped frame can precede device results or a completed transition.

| Median time to the next offscreen frame | 0.23.1 | 0.23.2 |
| --- | ---: | ---: |
| Appearance | 66 ms | 8 ms |
| Menu Bar | 12 ms | 7 ms |
| Back from About | 7 ms | 6 ms |
| About | 6 ms | 6 ms |
| Desktop & Dock | 7 ms | 7 ms |
| General | 7 ms | 7 ms |

The 95th percentile for Appearance went from 107 ms to 8 ms in these runs. This test measures repeated navigation. It cannot establish physical refresh rate, first launch latency or parity with another operating system. The interaction tests check mouse and keyboard focus separately, and the dark General screenshot is taken after returning from About.

Before recommending Cove, check real display reconfiguration with recovery access, file drags across applications, player identity matching, privileged workflows, service changes and the optional MCP client on a disposable account. Keep the default desktop reachable.

## 0.22 checks

`bash tests/check.sh` covers the shelf limit, duplicate removal, invalid drops, privacy gate, read-only font check and stale video thumbnails. The private Hyprland lab also needs wl-clipboard. It uses a real test window, records the focus and move requests at the service boundary and exercises Escape after repeated target changes. The Control Center lab stages media and devices and uses its own clipboard. Verify external file drag targets, physical monitors and playback matching separately.

A synthetic library with 3,000 still paths and nine cached videos took a median 95.35 ms to check the nine poster paths before the cache shortcut and 0.11 ms after it. Seven calls per version in a temporary home, excluding process startup, decoding and UI work. A cache miss still checks catalog membership. These timings describe one fixture and machine.

## 0.21 checks

Use `bash tests/dock-smoke.sh --mixer` with pipewire, pw-cli, pw-dump, pw-play and pw-record installed. A private server without a session manager hosts two null outputs, two silent playback streams and an unconnected capture stream. The harness clicks the real UI, verifies changed audio values and removes one stream. Output selection is handed to a stub. Hardware devices remain untested.

The icons test checks intermediate drawer widths and interrupts a closing panel before comparing settled frames. The nested Hyprland lab measures blur and background color transmission, verifies dismissal and opens Sound with sample data. The Control Center and mixer glass captures use staged names, controls, devices and player state. The reference was the Golden Gate desktop in DESIGN.md. [Smooth's design notes](https://github.com/fursonek/smooth/blob/main/docs/DESIGN.md) informed the review of motion and idle work. No Windows measurements were taken.

### Dock motion sample

In a disposable Sway session, the three-second pointer sweeps in `COVE_BENCH_SECONDS=3 bash tests/dock-smoke.sh --bench` measured these Quickshell process CPU percentages, where one busy core is 100%. The input rates are synthetic and say nothing about display refresh or dropped frames. The frame-based prototype was sampled separately with the same fixture. Treat small differences as noisy. A second physical display and a hardware frame trace are still needed.

| Pointer input | Stock Dock | Cove before frame sampling | Cove with frame sampling |
| --- | --- | --- | --- |
| 60 Hz | 1.67% | 5.67% | 5.00% |
| 144 Hz | 3.00% | 7.33% | 5.00% |
| 240 Hz | 3.67% | 7.33% | 6.33% |

## 0.20 checks

The nested Hyprland test uses a high-frequency black and white pattern and a wide red band. It measures stripe contrast in a bare area and under the actual Cove panel, then checks that the broad color still passes through. This distinguishes blur from a transparent overlay and an opaque fill. The test passes a simulated enabled flag to the panel, uses the real layer rule, and verifies Escape. Recordings, app accounts and the user's compositor are excluded.

The icons test uses Omarchy's installed Bar with staged tray entries and sample plugins. It clicks the leading chevron twice, exercises a native button between two drawer apps and compares the pinned controls pixel-for-pixel before, during and after expansion. It also checks primary, secondary and context actions, a disappearing app and Control Center rendering. The network state and tray artwork are staged. The settings editor test exercises persistence in a draft and ordering after a simulated app restart. Hardware-specific and real app menus still need hands-on use.

## 0.19 local checks

Use `bash tests/release.sh` to run the component checks, nested desktop tests, duplicate package builds and clean extraction. The local 0.19 run used the individual commands. The adapter tests use fake desktop commands. The lifecycle test uses the actual previous runtime when present and a simulated old manifest in a clean source tree. The 0.19 adapter drives activation in both cases.

The nested test adds both auto-hidden sides and closing a real unpinned test client under its menu. Private Sway tests cover a 125% output reconnected in portrait, rapid workspace changes, two-second Undo, pointer hover and release. Lock, share and recording events use test doubles. The language switch uses the installed translation component and a test language setting.

Reviewed the rendered Settings pages, Dock, menu and staged desktop against the Golden Gate reference. The active blue selection uses white text and custom accent labels choose dark or light ink. The compact test Dock has fewer icons and a darker tint than the reference. Captures demonstrate geometry and text rendering. Live blur, display contrast and screen readers still need hardware checks.

## Dock regression on Hyprland

Run `bash tests/hyprland-smoke.sh` on a development machine with a readable GPU render node, Hyprland, Sway, foot, Python 3, Quickshell and wtype. The script starts its own headless Sway output and nests a clean Hyprland session inside it. It clears session variables and isolates the home, runtime, commands and bus. The small nested-output.py adapter limits the parent xdg-shell version to 5 for Aquamarine 0.16. Dock input and grabs go through the nested Hyprland compositor directly. The test only sends keyboard and pointer events to those private sockets.

On 0.18.0, enabling layer keyboard exclusivity and a focus grab together caused Hyprland to clear the grab immediately. Hover sometimes concealed the issue, so the new test checks both the selected ID and the armed state. The initial 0.18.1 test passed three rounds with a pinned app, a real unpinned test window, Downloads, Trash, switching targets, clicking outside, Escape, same-icon dismissal and keyboard navigation into and out of a confirmation. It never confirms deletion. The test uses an NVIDIA render node for the nested output and software Qt rendering, with the Dock size and magnification at 0 and 0.13. It does not measure native GPU performance.

## Full-shell sampling

From an unpacked release run `python3 -B tools/profile.py --pid "$SHELL_PID" --seconds 60` with the Quickshell process ID for the session you want to measure. Repeat idle, pointer sweeps and workspace changes on matched displays with identical apps and power settings. Run again after a long session. The tool reads Linux process counters, memory and available DRM and power counters. It emits numerical results without paths or command lines. Missing readings are null. Engine time sums shared clients once per engine. Battery power is an instantaneous whole-device reading. Neither measures frame timing.

## Measured Dock costs

During 0.19 development a repeat of the four-second software benchmark measured 0.75% idle and 5.50%, 7.25% and 8.50% for the three sweep rates, against 0%, 2.25%, 3% and 4% for stock. RSS after motion was 130.5 MiB and 114.9 MiB respectively. Other test jobs ran concurrently. These short samples do not establish an improvement. The earlier baseline follows.

One headless comparison on Omarchy 4.6.1-1 with Qt Quick software rendering, Sway pixman, a 1024 × 768 output, one launcher grid and four synthetic pinned apps per Dock. The native window uses Omarchy's installed DockWindow component with a test model. Cove uses its Dock, ordering and motion components with file tiles off and magnification at 0.75. Both load the installed Commons module. Each row samples four seconds of the Quickshell process. CPU is a percentage of one logical core. RSS includes shared mappings. This is a component comparison, excluding the compositor and unrelated desktop services.

| Input | Stock CPU | Cove CPU | Stock RSS MiB | Cove RSS MiB |
| --- | ---: | ---: | ---: | ---: |
| Idle | 0.00% | 0.50% | 117.5 | 127.9 |
| Sweep at 60 Hz | 2.00% | 5.00% | 115.2 | 127.3 |
| Sweep at 144 Hz | 2.75% | 6.00% | 115.2 | 127.7 |
| Sweep at 240 Hz | 3.75% | 6.75% | 115.2 | 127.7 |
| Stationary hover | 0.00% | 0.25% | 115.2 | 127.8 |
| Idle after hover | 0.00% | 0.50% | 115.2 | 128.2 |
| Ten synthetic workspace changes per second | — | 0.75% | — | 128.4 |

Cove used about 13 MiB more resident memory after the sweep. The higher cost during motion includes magnification. Lower Magnification or select Reduce Motion to limit visual work. The rates above describe pointer events. Actual refresh rate, frame time, power draw and GPU load were outside this software run. Repeat with `bash tests/dock-smoke.sh --bench`. Set COVE_BENCH_SECONDS=20 for longer samples. Compare multiple runs on the same host before drawing conclusions.

## Reproduce from source

Use a development machine with Omarchy, Qt 6 declarative tools, Lua, Pillow, Sway, grim, wtype and jq. Run the scripts from the source root. The test harness provides disposable homes, private Wayland sockets and fake desktop writers. Do not reconnect it to a live session.

```bash
bash tests/check.sh
for mode in welcome icons privacy context windows bar service launcher menu multi actions overview; do
    bash tests/dock-smoke.sh "--$mode" || exit 1
done
bash tests/dock-smoke.sh
python3 -B tests/test_release.py
python3 -B tools/package.py
python3 -B tools/package.py --source
```

The main suite exercises adapter rollback and conflicts, font checks, QML at 100% and 125%, seven rendered Settings baselines, native validation and offscreen bar previews. Use `bash tests/check.sh --capture` to produce local captures. Compare them before updating tests/baselines. The multi-output test creates two virtual outputs at 100% and 125%. The isolated menu and workspace panels load installed Omarchy components. No user windows, notifications, recordings, Trash or Bluetooth devices are used.

To refresh the desktop and Settings demos run `bash tests/dock-smoke.sh --showcase --video` with the Sway lab dependencies, Python Cairo, FFmpeg and ffprobe. Omit `--video` for the two desktop stills. The gallery renders the Dock, Control Center and Settings from QML in a disposable session. It supplies sample devices, hardware, appointments and apps. No microphone, live clipboard or desktop capture is used.

The exporter waits for each QML layer before advancing. It composites the layers, pointer, window shadows and transitions on a fixed timeline. Each silent H.264 video contains 600 frames at 60 fps. The looping GIFs use a separate 20 ms clock. Each README animation has 500 frames. The marketplace reads preview.gif at the repository root, a six-second, 800 × 450 loop with 300 frames. preview.jpg provides a static alternative. Use `--showcase --listing` to refresh only the stills and the marketplace loop after rendering the videos. Check the Dock sweep, Activity slide, About navigation, wallpaper preview and Apply sequence after changes. These clips cannot measure desktop performance. Public CI runs portable checks only.

## Open hardware checks before a wider release

Use a separate test installation with disposable data and consent. Record Omarchy, Hyprland, Quickshell, graphics driver, outputs and scale. Compare stock and Cove on the same machine and wallpaper.

| Area | Coverage still needed |
| --- | --- |
| Clean system | Native add, enable, cancel, activate, update, conflict recovery and remove. Confirm editable files, unrelated widgets, pins and bindings survive. |
| Graphics | Intel, AMD and NVIDIA drivers at 60 and 144 Hz or higher. Compare frame times, GPU busy time and memory at rest and during hover, app switching and preview. |
| External screens | Docking, unplug, rotation, mixed DPI and refresh, suspend and resume. Confirm popups, focus and window destinations. |
| Laptop | Compare idle discharge at fixed brightness and power profile. Test low battery, Bluetooth reconnect and audio switching after wake. |
| Privacy | Lock during overview, menu and screen capture. Verify previews disappear, unlock works, sharing indicators remain visible and stop controls work. |
| Compatibility | Third-party widgets and tray menus, alternate browser, terminal and file manager, Flatpak and Electron text, custom shortcuts and non-English labels. |

Keep issues focused on one reproducible interaction. Never attach live.json, shell configuration, network data, window titles, full logs or private media.

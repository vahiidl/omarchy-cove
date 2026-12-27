# Local Blood build

Cove's local Linux build uses Blood 0.0.24 for 33 data requests, desktop preference edits, opening Trash and handing files to an app. Omarchy 4.6 loads the same QML widget and service. Only Activity Monitor and the shared status sampler stream data.

`native/status.blood` reads aggregate CPU and memory from procfs once for all outputs. It warms up for 280 ms and then samples every five seconds. With resource graphs enabled the same process includes network counters and samples every three seconds. Locking the session or disabling both consumers stops the stream. Dashboard falls back to in-process reads in the portable build. Five local bar samples over 15 seconds showed 3,084–3,104 KiB RSS for the helper alone. This is not a measurement of total shell memory or frame rate.

The [Blood project](https://github.com/anomalyco/blood/tree/v0.0.24) describes this toolchain as pre-alpha. The package pins the compiler and uses its standard library. The [performance guide](https://github.com/anomalyco/blood/blob/v0.0.24/docs/guide/perf.md) covers borrowing, buffer reuse and allocation costs.

## Build and verify

Use the [0.0.24 compiler](https://github.com/anomalyco/blood/releases/tag/v0.0.24) with Clang. Build on the target architecture. Run these commands from the source checkout.

```bash
bash tools/build-native.sh
python3 -B tests/native.py --binary dist/native/vahid.cove/cove-native --runs 25
bash tests/native-ui.sh
COVE_TEST_NATIVE=1 bash tests/check.sh
COVE_TEST_NATIVE=1 bash tests/dock-smoke.sh --context
COVE_TEST_NATIVE=1 bash tests/dock-smoke.sh --service
COVE_BENCH_SECONDS=3 bash tests/dock-smoke.sh --bench
```

The build runs the language tests, checker, lint and generic CPU release build. It compares results to the portable helpers in a disposable home before staging a single plugin under `dist/native/vahid.cove`. Validation leaves the live installation alone. The tests use fake desktop commands and real Linux read-only hardware counters. The offscreen lab and private Sway session use separate display and IPC environments. Keep lab screenshots private.

## Ownership and rollback

- `ui/Backend.js` dispatches requests with argument arrays. The staging step enables Blood only in its output tree. Python remains the default in a portable Git checkout. To compare a single read against Python, remove its name from the page list in the source and rebuild. Run the tests again after restoring the page name.
- `native/devices.blood`, `pages.blood` and `controls.blood` build the values and choices consumed by Devices, DeviceControls and SystemHub. `changes.blood` holds the same nonblocking lock as Cove's Python adapter, checks the previous value and allowed choices, runs one desktop command, then verifies its result. A failed write is never retried automatically.
- `monitor.blood` samples aggregate CPU for the history graph. It collects other data for the current tab. The first interval is 280 ms and later intervals are two seconds. Switching tabs restarts sampling. Closing or hiding the page stops the process.
- `files.blood` keeps the 24 most recent downloads, bounds text previews and skips symlinks. `dock.blood` checks local file URLs and desktop entry file support before launching GIO. Empty Trash remains a separate confirmation in FileStack. `agenda.blood` reads local and UTC calendar events and reminders. Calendars with named time zones use the existing Python ZoneInfo path.
- Python still owns desktop activation, backup and recovery, profiles, theme and wallpaper processing, font checks, DBusMenu and the optional MCP adapter. QML owns rendering, hit testing and animation. Lua handles Hyprland integration.
- To return to the portable build in the lab, run the standard tests without `COVE_TEST_NATIVE`. No settings migration is needed. Keep this experimental tree separate from an installed checkout. For an installed manual build, preserve your current configuration and original backup and use the [recovery and removal instructions](release.md#recovery). Avoid overlaying a custom build on a managed installation.

## Measurements

On an i7-13700K, Omarchy 4.6.3-1 and Quickshell 0.3.2, the dedicated UI test creates a fresh SystemHub per visit. It measures until the first frame swap after records arrive, with offscreen software rendering. Each sample set skips three warmups per page and measures 20 visits. All figures below are milliseconds.

| Page | Python median | Blood median | Python p95 | Blood p95 |
| --- | ---: | ---: | ---: | ---: |
| About | 51 | 6.5 | 55 | 7 |
| Activity Monitor, Resources | 70.5 | 7 | 84 | 11 |

The Resources result includes skipping hidden sensor and process lists. These figures describe populated content on a newly created page. They do not measure display FPS, desktop startup, repeated visits to an already cached pane or time to a valid CPU delta.

The process test alternates launch order for 25 warm-cache runs per implementation. The time is the median from process launch to the first complete JSON line. Peak resident memory is the median of three separate Linux VmHWM observations at the first write. A full pipe holds the process for sampling. This excludes the parent shell and external command processes.

| Request | Python ms | Blood ms | Python MiB | Blood MiB |
| --- | ---: | ---: | ---: | ---: |
| General | 28.23 | 1.84 | 19.39 | 3.05 |
| 100 shortcuts | 33.61 | 2.15 | 19.34 | 3.03 |
| Downloads, 512 sample photos | 34.15 | 2.34 | 19.60 | 3.03 |
| Desktop files | 41.75 | 2.39 | 23.06 | 3.38 |
| Launcher aliases | 31.26 | 3.01 | 19.33 | 2.91 |
| Agenda | 31.56 | 1.75 | 19.79 | 3.09 |
| Hardware | 28.23 | 1.93 | 20.32 | 3.09 |
| Network | 34.95 | 4.56 | 20.24 | 3.01 |
| Plugins | 34.17 | 1.80 | 20.24 | 2.99 |
| Activity Monitor, all groups | 66.15 | 24.48 | 20.45 | 3.10 |

External commands such as NetworkManager, Omarchy and Hyprland use fixtures. Real command and device latency will vary. CPU, storage and sensor values come from the test host. The full monitor comparison requests every group from both helpers.

### Stock Dock comparison

The private Sway test drives the stock and Cove Dock separately using the software renderer. Each phase lasts three seconds. Both rounded to 0% of one CPU core when idle. At 240 synthetic pointer updates per second, the stock Dock used 3.67% and 115.5 MiB RSS, while Cove used 6% and 125.6 MiB. Cove draws the magnification wave and uses a taller surface to keep menus anchored. The helper is inactive during pointer movement. The result does not establish a performance advantage over stock Omarchy.

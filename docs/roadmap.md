# Cove 0.23 beta readiness

Community beta for Omarchy 4.6. Use the [test report](testing.md) and [recovery guide](release.md) alongside this checklist. Keep Super+Space on Omarchy.

| Area | Local evidence | Remaining field checks |
| --- | --- | --- |
| Menu Bar and blur | One icon editor and drawer, private bar input checks and a measured nested Hyprland blur test. | Long sessions with app-specific menus, changed tray IDs and different GPU drivers. |
| Sound | A private PipeWire graph tests two silent playback streams, mute, volume, capture exclusion, removing a stream, and switching devices through a stub. | Physical device changes, reconnects and Bluetooth profiles. |
| Dock | Nested Hyprland with a real test window, repeated right-clicks, outside click, Esc, target switching, disappearing windows and auto-hidden side Docks. Private Sway tests cover reorder, both scopes, file targets and timed Undo. | Longer use across physical displays and input devices. |
| Lifecycle | Temporary homes exercise setup cancellation, activation, 0.18.1 runtime replacement, interrupted migration, later edits, restore and simulated removal. Local configuration conflicts stop updates. | Real second account, native repository update and removal on a second desktop. |
| Privacy | Lock, monitor and region events and recorder status are simulated. Tests check protected titles, preview gating and restoration. New installations start with history and bodies off. | Real portal share, recording, lock, suspend and resume. Enable presentation mode manually before sharing. |
| Applications | Address-specific actions, mapped and tray-only models, Wayland test window, file-manager routing and font-index checks. | Actual Electron, Flatpak and XWayland applications, alternative file managers, native launcher and third-party plugins after theme changes. |
| Displays | Virtual 100% and 125% outputs, hot removal and portrait reconnection. | Mixed physical refresh, docking, sleep and device reconnection across Intel, AMD and NVIDIA. |
| Performance | Component benchmark, skipped idle magnification work, stale geometry cleanup and opt-in process sampling. | Matched stock and Cove full-shell runs, long sessions, frame timing, power and GPU measurements. |
| Visual and accessible controls | Real QML captures, keyboard menu navigation, focus cues, accent contrast, reduced motion and live Dutch and German core labels. | Full translation, assistive technology and physical contrast checks. |
| Recovery | Copyable allowlisted report, targeted repair tips, private snapshots and resume checks. | Rehearse native recovery after a real upstream change. |
| Optional features | Stage ordering, member cycling, exported menu state checks, placement bounds, widget reset and notification action gating. | Real multi-app groups, live DBusMenu exporters and sender-specific actions. |
| Community | Local preview, release checklist, templates and [pilot plan](community.md). | External pilot and marketplace submission pending. |

Run `bash tests/release.sh` before distributing. Treat an unresolved settings loss, text failure or privacy leak as a reason to hold the public beta.

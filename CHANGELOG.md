# Changes

## 0.24.5 · Alt+Tab

- Releasing either Alt key now has a second way to finish switching. If only the Alt+Tab shortcut arrives, Cove selects the highlighted app after a short pause.
- The first switch after startup checks the active window even while the shell is still loading its focus history.

## 0.24.4 · Workspace recovery

- Cove records the complete workspace layout plan before applying it. Recovery preserves later edits and checks the restored files before reporting success.
- If a restore stops partway through, you can rerun the recovery command.

## 0.24.3 · Setup recovery

- Recover an interrupted first activation from the terminal, even if the shell cannot load. Cove records the intended changes before applying them and keeps the recovery record until restoration finishes.
- Protect later changes to your preferences, wallpaper and pinned apps. A modified Cove block in Hyprland requires manual review.

## 0.24.2 · Notification stacks

- Click anywhere on a stack to expand it. Click a single or expanded notification to open it. The count now appears beside the sender.

## 0.24.1 · Notifications, menus and Arc intros

- Open a notification directly, including older links and Cove font warnings. Use Show and Show Less to manage the stack.
- Mark the current selection in Settings menus. Support keyboard navigation and long lists in both appearances.
- Keep the Trash count attached to its icon during Dock magnification.
- Play a short intro for Arc Light and Arc Dark when Omarchy allows animations. The desktop settles on the original 4K still.
- Refresh the native lock field and add a preview in Energy. Cove Checks reports the active lock palette.

## 0.24.0 · Status row and input sources

- Reserve the weather slot while offline and open the drawer at its final width. Keep native agents, indicators and third-party actions in their existing order.
- Show CPU or memory in a fixed-width readout. Click the language badge to select a configured layout, open emoji, inspect the keyboard or change keyboard settings.
- Group Omarchy crash reports in Notifications when recent history is enabled. Keep the diagnosis action and an option to retain banners.
- Cancel stale app switches on focus changes or after 2.5 seconds of inactivity. Limit repeated font warnings across reloads.
- Add an optional local Blood build with a shared resource sampler. The portable installation still works without a compiler.

## 0.23.2 · Faster Settings navigation

- Refresh the desktop and Settings demos with two silent 60 fps videos and looping previews.
- Return with the mouse without highlighting a row. Keyboard navigation still reveals focus.
- Reuse Appearance, Desktop & Dock, Menu Bar and machine information within a Settings window. Keep dynamic readers tied to their page.
- Use small artwork for previews, create only the control a row needs and start loading detail data on the next event loop turn.

## 0.23.1 · Settings navigation and wallpaper previews

- Open detail pages within each sidebar section. Back and Forward restore your place. Keep drafts when moving between pages.
- Align Network rows, join related values with a separator and use one drawn arrow for pickers.
- Repaint the wallpaper preview when an image is already cached and show existing video posters.
- Cancel pending device initialization when leaving a page.

## 0.23.0 · System Settings

- Group controls under 20 sidebar sections. Expand related settings in place and use the same order in compact windows. Retire the shortcut grids, menu directory, Overview, Favorites and Customize.
- Remember expanded rows across Back and Forward. Resolve exact names before keyword matches. Ask before discarding Cove drafts through the red button or Escape.
- Filter icons and move any result to either end of the full menu bar. Load small preset previews, hide disabled widget choices and show named values in Review.
- Consolidate status visibility and DNS choices. Honor preset accents after a custom color and label Do Not Disturb consistently.
- Load only the selected controls, limit large result lists, and check native changes before leaving a section. Preserve older preference files and the native Super+Space menu.

## 0.22.0 · System Settings, Activity and window previews

- Add 28 Settings destinations including the live activity monitor, defaults, hardware, software, display modes and a searchable index of installed Omarchy groups.
- Star pages and review pending values. Detect stale choices, retain unrelated changes and verify direct native writes. Add blur effects, snapping, pointer, input and accessibility choices.
- Copy a Markdown summary or an opt-in, read-only MCP configuration. No client configuration is edited by Cove.

- Click a live Dock preview, drag to a neighboring desktop or control a matching media player. Keep one keyboard grab across menu target changes.
- Open Activity for Focus time, recording, upcoming events and media. Keep up to ten text selections and file references in a temporary shelf. Clear personal items on lock and presentation privacy.
- Tune panel contrast to the wallpaper and align switching, settings and notification motion with reduced motion preferences.
- Skip cached wallpaper poster work. Alert on a returning, verified font conflict without modifying the cache.
- Add portable release checks and private compositor coverage for preview gestures and Activity.

## 0.21.0 · Control Center and motion

- Recognize exact moves between Omarchy’s drawer and pinned row during upgrades. Keep the active widget order and reject conflicting edits.
- Click Sound to adjust playback streams independently, mute one app, or change the output or input. Back and Escape return to the same panel. Presentation privacy hides stream and device names.
- Reworked the glass rim, shadow, motion and icons. Control Center scrolls on short displays. Panel transitions can reverse and release input as soon as dismissal starts.
- The status drawer opens toward free space. Dock magnification follows the latest pointer position once per frame. Dock tiles compress on press and show amber for apps requesting attention. Press feedback preserves fixed click targets.
- Reuse the current blur setting across popups. Release extra audio subscriptions after leaving Sound. Respect reduced motion and solid surfaces.

## 0.20.1 · One status row

- Keep the chevron at the left edge and reveal apps and Omarchy widgets together in their saved drawer order. Pinned controls stay put.
- Match the shell’s icon slots and optical size. Refine Ethernet, the Control Center switches and the expand and collapse arrows.
- Preserve the original plugin objects, settings and click actions on upgrade.

## 0.20.0 · Menu Bar and glass panels

- Find tray apps, Omarchy widgets and system controls in one list. Drag or use arrows, move to either end, pin, hide or reveal through a single chevron. Preserve native widget settings and app actions.
- Control Center, notifications, calendar and the application menu now have their own compositor surface. The density control changes the full panel. Stage, widgets, previews and Quick Look also have explicit blur rules.
- Opaque fallback for disabled blur, a dedicated Ethernet symbol and migration checks for previously removed widgets. The user's existing bar background stays selected.

## 0.19.0 · Presentation privacy and Dock refinements

- Removing an app pin offers Undo for two seconds. Hovering pauses the timer. The toast clears half a second after you leave.
- Presentation mode hides personal details in Cove. The preview switch now covers Mission Control, Stage, switching, Dock hints and minimize animations. New installations start with notification bodies and history off.
- Stage keeps unrelated apps with matching names separate. Right-click a group to cycle its windows. Exported menus show checks and shortcuts and recheck items before invoking them.
- Core Dock and Control Center labels follow Omarchy in Dutch and German. Updated contrast, keyboard focus, widget reset and Diagnostics report preview.
- Added checks for side Docks, privacy, display reconnection and interrupted updates, plus a manual upgrade from the unmodified 0.18.1 runtime.

## 0.18.1 · Dock menus

Hyprland now handles outside clicks and keyboard input through a single focus grab. This fixes app and file menus losing the grab immediately after right-click. The update preserves existing desktop preferences.

## 0.18.0 · Local beta

This single beta includes the following development milestones since 0.13.3. The intermediate milestones were not separate public releases.

- **0.14** adds compatibility checks, a setup preview, optional layout and wallpaper preservation, guided restoration and recovery without shell IPC.
- **0.15** adds keyboard navigation for Dock menus, a shared magnification curve, side-Dock motion, a populated Trash icon, notification undo, clearer device states, Settings transitions and six original native 4K prints.
- **0.16** adds a reproducible stock Dock comparison, higher input rates, synthetic workspace changes and a hardware test plan.
- **0.17** adds the wave logo, light and dark screenshots, silent demo, animated preview, issue forms, automated checks and versioned visual baselines.
- **0.18** packages the local beta with an attribution-free license for original work, documented updates, troubleshooting and a release checklist.

## 0.13.3

Opening Trash targets the appropriate Files view. Empty Trash still requires a separate destructive confirmation.

## 0.13.2

Dock menus target the selected window or file tile. Downloads and Trash can be hidden independently.

## 0.13.1

Added read-only font cache diagnostics and an explicit backup and repair action for a verified conflict.

## 0.13.0

Added customization, profiles and workspace controls while preserving Omarchy’s menu.

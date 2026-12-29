# Using Cove

[![Opening About, returning to General and choosing a wallpaper](../media/settings.gif)](../media/settings.mp4)

[Watch the silent System Settings walkthrough](../media/settings.mp4) · 10 seconds

## Activity and shelf

Open **Control Center → Activity**. Choose a duration in Focus to see remaining minutes here. The next two reminders or local calendar events appear when available. Choose **Add clipboard** to retain plain text or drop local files and text on the drop zone. Drag the label to another app, or click Copy for text or the file URI. A file stays in its original location. Clear removes the references. Each display has room for ten items. Lock, presentation privacy and shell reload discard them. Clearing the shelf leaves the system clipboard and any external clipboard history intact. Avoid putting secrets on it.

## On the desktop

- Point at a running Dock tile and enter the thumbnail for live updates. Click to activate. Drag within the thumbnail to the right or left target to move to the next or previous numbered desktop. Release over the middle to cancel. Playback buttons appear only for a unique matching media player.

- Select the Omarchy mark for the menu, a workspace number to switch, or the active app name to find windows. Click the active workspace shape to cycle layouts. Double-click empty bar space to change the background. Rapid clicks on workspace icons leave the background alone.
- Click Apps in the Dock or press Super+Alt+Space for the app grid. Right-click a launcher to pin or remove it. A dot marks running apps. Click the active app to minimize it and click again to restore. Middle-click opens another instance when supported. Right-click a running app for its windows, desktop actions, minimize or restore, pinning and Quit.
- Drag a Dock icon with the left mouse button and release it between neighbors. Dragging a running launcher into the pinned group keeps it there. Moves among unpinned apps last for the session. Release near the shelf to preserve the pin or pull farther away to remove it.
- The Dock reserves its edge when always visible, including during maximize. Adjust size, hover magnification, auto-hide and running indicators under Desktop & Dock. Set Magnification to Off to keep icons at rest. Choose Transparent, Frosted or Opaque under Menu Bar. Appearance controls the tint of the Dock and background blur. Windows controls the focused border. With pointer focus enabled, the border follows the hovered window.
- Command+Space (Super+Space) opens the built-in Omarchy menu. Cove themes its surface through Omarchy’s menu palette. Alt+Space is free for your own shortcuts.
- Alt+Tab cycles apps in recent order. Add Shift for reverse, release Alt to switch, or press Alt+Escape to cancel. If the switcher ever stays visible, run `omarchy-shell coveDesktop cancelSwitch` to dismiss it without changing apps.
- The gear opens System Settings. Choose Windows for separate current and default workspace layouts. Changes in the form are staged until Apply. The Revert button discards pending values. Device actions take effect immediately. Network, sound, power, display, Bluetooth and notification controls stay inside Cove. Under Wallpaper, choose **Follow Appearance** to switch Arc between light and dark when you apply an appearance in Cove. Choose **Arc Light** or **Arc Dark** to keep one version. Search personal media and installed themes below the Cove originals.
- In **Menu Bar**, choose which status icons to show, add a battery percentage, or switch the clock to 24-hour time and hide its date. Hide System Settings for a shorter row. System Settings remains available from Control Center.
- Fresh activations use Cove device icons and the Arc pair. Click a device icon to open its Settings page. Turn off **Use Cove status icons** for native Omarchy device panels. Active app icons retain their own artwork and menus.
- The two switches open Control Center. Use Focus there to silence notifications. Click the time for Notifications. Click a stack anywhere to expand it. Click a single or expanded message to open its link, saved screenshot or running app. **Show Less** folds the group again. Cove font warnings open **Diagnostics → Cove Checks**. Some archived actions expire or have no destination. Clear All hides the listed notifications in Cove only. Select **Undo** within six seconds to bring the last dismissed group back. Right-click the time for the calendar.

## Wallpaper and lock screen

**Follow Appearance**, **Arc Light** and **Arc Dark** include a 2.4-second intro. Omarchy plays it when selecting the wallpaper or starting a session if both background intros and animations are enabled. The image stays still afterward. Choose **Gold**, **Lake** or **Coast** for an always-static background.

In **Energy**, select **Preview** beside Lock Screen. Click to exit. If the colors look wrong, check **Diagnostics → Cove Checks → Lock screen**. A personal lock palette in `~/.config/omarchy/shell.toml` takes precedence. The first sign-in screen and disk unlock run before Cove loads.

## App volume

Select **Control Center → Sound** above the volume slider. Click a speaker to mute one playback stream or drag the slider to change its level. An app with several playback streams may appear more than once. Choose an output or input below the sliders. Use the gear for Sound Settings or Back to return. Escape also returns when the panel has keyboard focus. A silent app with no playback stream has no slider.

**Presentation privacy** replaces stream and device names with numbers. Volume changes apply to the audio session immediately. They need no Settings confirmation.

## Menu Bar icons and blur

Open **System Settings → Menu Bar**. Drag an icon by its handle or use the ••• menu to move it. To put Steam at the far right, filter by Steam, select Pin, then choose **••• → Move to End** and Apply. Moves use the full bar order even while filtered. Use the same row to undo a change or choose Revert before applying.

- **Pin** keeps a running app visible. **Drawer** puts it behind the chevron. **Hide** keeps it off the bar until you choose another mode. The chevron is at the left edge of the status row. Click to reveal unpinned items between it and the pinned icons. Right-click to open the editor.
- The editor remembers configured apps while offline. Apps sharing one tray ID share a preference. Native widget groups remain intact. Pinned items and drawer items each follow their order in the editor. App artwork, activity colors and text readouts are supplied by their plugins. Control Center stays reachable for settings and recording controls.
- With **Use Cove status icons** enabled, the language badge lists configured keyboard layouts. Select a layout to switch matching keyboards together. **Emoji & Symbols** opens Omarchy’s picker. **Show Keyboard Viewer** shows the main typing keys and their Shift layer for the active layout. **Keyboard Settings** opens Cove. Right-click cycles the input method or layout.
- The compact processor readout supports Adaptive, CPU and Memory. Click to open Activity Monitor, middle-click for btop or right-click to cycle the display for this session. Choose **Use the original System Monitor** to restore its dashboard and other modes. Turn off **Use Cove status icons** for the original weather, keyboard and device widgets. A cloud reserves the weather slot while the native forecast loads.
- With recent history enabled, Cove asks Omarchy to dismiss recognized crash banners into its history. Click the clock and expand **Crash Reports** to diagnose a specific process. Select **Notifications → Keep crash banners on screen** to keep Omarchy's sticky alerts. Other notification delivery remains native. A banner may appear briefly before Omarchy archives it.
- Device availability and When Active still apply. If you turn off Cove device controls, Omarchy handles those devices. Menu Bar → Control Center sets the default for new tray apps.
- For a blurred top strip, choose **Frosted** in Menu Bar. Transparent leaves the wallpaper sharp. Panel blur is independent. Check **Appearance → Glass & blur** for the global switch. **Appearance → Glass & Contrast → Panel density** controls how much color comes through. Reduce transparency and Increase contrast deliberately make cards solid.

## Privacy and shortcuts

Use **Privacy & Security → Presentation mode** before sharing. A purple indicator marks privacy mode and red marks verified Omarchy recording. Automatic detection is best effort. Sharing one window, sharing before a shell restart or using a different recorder can bypass detection. Check native notifications, other apps and visible desktop content separately. Use **Desktop & Dock → Show window previews across Cove** to disable screenshots even outside presentation mode.

New setups hide message bodies and skip history until enabled in Notifications. A summary can still contain personal information. Private and hidden senders and dismissed latest messages do not offer shortcuts in Cove. Actions opens Omarchy’s native picker. Open Latest uses the newest live notification at invocation time, which can change as new notifications arrive.

Right-click a Stage group to cycle through its members. Click to raise the group with the most recently active member on top. Double-click a widget handle to return that widget to its default geometry.

## Dock menus

When you remove an app pin, **Undo** appears for two seconds. Move over it to pause. It closes half a second after you move away. If it has closed, right-click the running app and choose **Keep in Dock**.

After opening a Dock menu, use ↑ or ↓ to select, Home or End to jump, Enter to choose and Esc to dismiss. Right-click **Downloads** to show the stack. Click **Trash** or choose **Open Trash** from its menu to see the Trash view in Files. To empty it, right-click **Trash** and select **Empty Trash…**. Confirming permanently deletes all items in the system Trash. Choose **Cancel** to keep them.

**Remove from Dock** hides only the selected tile. Bring either one back in **System Settings → Desktop & Dock** using **Show Downloads in Dock** or **Show Trash in Dock**. Your folders and files stay intact.

**Quit** uses the app's own Quit or Exit action when available. Otherwise it asks Hyprland to close the windows listed in the menu. Some apps prompt to save or keep running in the tray. **Close Window** on an extra window targets just that window.

## Personalize Cove

Expand the relevant row in [System Settings](settings.md). Changes to Cove preferences stay in a draft until Apply. Diagnostics → Backups & Recovery exports preferences to a new JSON file or imports a draft. General → Desktop Profiles includes recently applied changes and undo.

- **Desktop & Dock → Dock Animation** controls recent apps, attention and animation timings. The hide delay appears when auto-hide is on. Hover over a running app for a still. Minimized windows show a diamond. Protected or unavailable captures fall back to the app icon. Drop local files on an app that accepts files or URLs. Trash shows an item count.
- **Appearance → Glass & Contrast** controls contrast, transparency, wallpaper adaptation, density and optional hex colors. Use an empty color field to return to the default.
- **Apps → Per-App Settings** assigns an icon, a desktop and a starting window position. Enter a shared Stage group name to raise matching windows together from the optional side strip. Notification preferences affect the Cove list and badges. Omarchy owns alert delivery and the actions on the latest active notification.
- **Desktop & Dock → Desktops & Hot Corners** names spaces, sets their wallpaper and chooses four corner actions. A light and dark wallpaper pair can follow Appearance. In Mission Control, drag a desktop to rearrange its thumbnail or right-click its name and press Enter to save. Windows keep their Hyprland workspace numbers.
- **Desktop & Dock → Widgets & Files** offers a calendar, clock, Now Playing, weather, battery, activity and Up Next. Drag the top handle or resize from the lower right. Desktop files and stacks are optional. Select a file and press Space for Quick Look. Double-click to open it.
- **Menu Bar → Control Center** sets the default drawer behavior and six Control Center shortcuts. Use the main Menu Bar page to arrange individual icons. Open Sound’s arrow to switch devices. Supported players expose artwork, progress and seeking. **Keyboard → Cove Shortcuts** adds optional Super+Shift+function key actions after checking for conflicts. Command+Space stays with the Omarchy menu.

See [implementation and limits](live.md#013-ownership-and-limits) for supported formats, hardware requirements and recovery.

## Everyday controls

- **Desktop & Dock → Open windows** starts on Current Workspace. Choose All Workspaces to see the same running windows everywhere. The first window shares its app’s tile. Each additional window gets a separate tile. Tray-only applications stay in the bar. Shared pins remain visible across desktops unless you enable **Customize pins per workspace**.
- Drag an app from the grid onto the pin strip. Pull a pinned icon away from the shelf until **Remove** appears, then release to unpin. Undo stays available briefly. Drag the divider to resize. Right-click Apps to open Desktop & Dock settings. Open Downloads for the latest items or Trash for the file manager. Dropping local files on Trash requires confirmation.
- In Cove Settings, yellow minimizes to the Dock and green toggles zoom. Hover over green for half and quarter placement. For other windows, use **Arrange Window** in their Dock menu. To see the current app’s windows, choose **Show All Windows**.
- Choose **Mission Control** from the active app menu to select a window or drag it to another desktop. Use the plus sign to create one. Try the optional hot corner or four-finger swipe in Desktop & Dock. Leave the gesture disabled if you already use it.
- **Control Center → Edit** rearranges modules and lets you drag device icons between the bar and Control Center. Under **Menu Bar**, choose Pin, Drawer or Hide. Visible device icons can also be limited to times when the device is active. The Focus arrow offers timed sessions. The six round buttons open recording options, reminders, clipboard history, Energy, Appearance and System Settings. Hover to see an action’s name. The recorder switches to Stop during a recording. Pending reminders show a count and open the native reminder menu. Stay Awake remains on the bar with active security warnings.
- **Appearance → Auto** switches at 07:00 and 19:00 local time. Select **Follow Appearance** in Wallpaper for the Arc pair. Find **Prism** in the wallpaper library. Use **4K and up** to find the [California photos](artwork.md), personal images and theme images at native resolution. Check the wallpaper, icon style, glass and accent together in Appearance before applying.
- Enable calendar and media widgets under Desktop & Dock. Weather requires a separate opt-in and uses the Omarchy weather command every 30 minutes. Wallpaper clicks to reveal the desktop, window previews and per-workspace pins have separate controls.
- **General** saves Work, Personal and Presentation profiles. Loading a profile immediately applies its appearance, wallpaper, shared Dock preferences and pins, current workspace layout and Focus. Recent Cove Changes can undo individual saved preference changes. Read [live mode](live.md) for scope and recovery.

## Missing text in apps

If a conflicting index reappears while Cove is active, look for a notification pointing to Diagnostics. Cove keeps font choices local to its own components. The preflight, activation and upgrade commands report a `fontCache` status. If it says `conflict`, a per-user index can hide installed system fonts from some apps. In **System Settings → Diagnostics → Cove Checks**, choose **Back up and repair**, or run this command from the extracted or installed plugin directory.

~~~bash
python3 -B cove.py repair-fonts
~~~

Fully quit and reopen affected apps after repair. Only a rejected duplicate with a verified system fallback and its direct cache links move to a private backup. A clear result rules out this particular conflict. If the check is unavailable, see [font recovery](live.md#font-recovery). Installation and shell startup never change your font cache.

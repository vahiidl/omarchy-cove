# System Settings

Choose a sidebar section. A right arrow opens a page within that section. For example, open General → Storage, then click Back to return to your place in General. Forward reopens Storage. Using the keyboard to go back highlights the row so you can continue with Tab. A down arrow opens a list of choices. In a narrow window, the title also lets you choose a section.

Use **Ctrl+F** to search the sidebar. For example, type “Default Apps” and press Enter to open that page under Apps. **Ctrl+/** opens Keyboard. **Alt+Left** and **Alt+Right** move through page history. Escape clears a search, goes back from a detail page or requests closing the window.

![General with a sample machine in an isolated light session](../media/general.png)

## Where to look

| Section | Controls and information |
| --- | --- |
| General | About, Versions & Update History, storage, language and region, login items, accounts, desktop profiles, recent changes and system behavior |
| Accessibility | Window opacity, dimming and reduced motion |
| Appearance | Theme, accent, glass, blur, contrast, custom colors, fonts, icons and palette previews |
| Desktop & Dock | Dock size, pins, running windows, Mission Control, animation, desktop files, widgets, wallpaper overrides and hot corners |
| Menu Bar | Icon order and visibility, clock, device activity rules and Control Center shortcuts |
| Wallpaper | Base wallpaper, appearance pair and personal library |
| Windows | Layout, window management, borders, corners, shadows and workspace information |
| Apps | Default apps, per-app rules, package counts, plugins, agents and hooks |
| Wi-Fi, Bluetooth, Network | Join wireless networks in Wi-Fi. Connect accessories in Bluetooth. Use Network for Ethernet, DNS and VPN information. |
| Displays, Sound | Display brightness, night light and monitor layout. Audio input, output, volume and mute. |
| Notifications, Energy | Do Not Disturb, message previews, power mode, Stay Awake, lock timers and Sleep & Charging |
| Keyboard, Mouse, Trackpad | Shortcut list, Cove shortcuts, layouts, repeat, pointer behavior, scrolling and gestures |
| Privacy & Security | Presentation mode, security service status, camera devices and capture folders |
| Diagnostics | Cove checks, safe report, optional font repair, backups, recovery, Activity Monitor, system health, drivers and services |

## Saving and undoing

- **Review** compares saved and proposed Cove values. Revert cancels the draft. Apply checks edited fields against the current desktop. If another window changed the same value, reopen Settings and review it again. Closing the window asks before discarding an unapplied draft.
- Device actions such as muting a speaker take effect immediately. **Apply now** on a native control checks the old value, runs the installed helper and reads the result back. Finish pending Cove edits first. Record a working monitor mode before changing it. The system font helper can affect other apps. Reverse a native change by choosing the previous value. These preferences belong to Omarchy and survive Cove removal.
- **General → Desktop Profiles** saves a desktop setup or restores a previous change. **Diagnostics → Backups & Recovery** exports applied Cove preferences as JSON or imports them as a draft. Keep exported files private. Copy summary includes a short list of presentation and idle settings.
- For removal, select **Diagnostics → Backups & Recovery → Return to Omarchy** and review the restore action. See [recovery and uninstall](release.md#recovery).

## System tools

Use Super+Space for Omarchy’s menu, including software installation, updates, authentication, regional configuration and other privileged actions. Some rows show current values only. Edit opens a named configuration file in your editor. Saving and undo then belong to that editor. Avoid replacing a managed Cove section by hand.

**Apps → AI & Agents** can copy a read-only MCP configuration. Merge only the Cove entry into a trusted client that supports stdio MCP. Remove that entry to disable it. The optional tools return scalar appearance and idle choices or installed menu group titles. Neither can apply changes. Cove registers no server and reads no agent history or credentials.

The [testing notes](testing.md) cover simulated devices, display limitations and outstanding field checks.

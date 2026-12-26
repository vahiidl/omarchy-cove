# System Settings

Open Settings from the menu bar. Use **Ctrl+F** to find a page or control, **Ctrl+/** for keyboard shortcuts and **Alt+Left** or **Alt+Right** to revisit a page. Star a page, then Apply to save it to Favorites. The narrow layout uses a page picker.

## What changes when you click

- **Review** compares saved and proposed Cove values. Revert cancels the draft. Apply checks the edited fields against the current desktop. If another window changed the same value, reopen Settings and review it again.
- **Apply now** on a native control changes the named system preference immediately. Finish pending Cove edits first. The helper checks the old value, runs the installed command with a validated choice and reads it back. If a helper requests authorization or a terminal, finish there and refresh. To reverse a native setting, select its previous value. These preferences belong to Omarchy and survive Cove removal.
- **Open** on an Omarchy group summons the installed menu. The native menu decides which actions are available on this hardware. Read confirmations in the native tool. Opening an editor delegates saving and undo to that editor. Never replace a managed Cove section by hand.

![The searchable Omarchy directory in an isolated light session](../media/directory.png)

## Where to look

| Goal | Page | What you can do |
| --- | --- | --- |
| Check system activity | Overview, Activity Monitor, System Health | Check memory and CPU, per-core load, network and disk rates, sensors, top processes, failed units, free space and the font index. Samples stay in the window. |
| Personalize the desktop | Appearance, Fonts & Themes, Wallpaper, Menu Bar, Desktop & Dock | Preview colors and wallpaper, adjust blur and its effect, choose installed fonts and icons, and organize status items. The system font helper can affect other apps. Keep the matching Cove theme active during upgrades and restoration. |
| Manage windows | Windows, Workspaces, Customize | Change layout, split and snap settings, organize desktops, assign apps and choose per-desktop wallpaper. |
| Change input or displays | Keyboard, Shortcuts & Input, Mouse, Trackpad, Displays, Display Modes, Accessibility | Adjust repeat, gestures, drag, pointer, zoom and motion. Select output, advertised mode, scale or rotation. Edit monitor layout and bindings in Omarchy’s files. Record your working mode first. |
| Stay connected | Network, Wi-Fi, Bluetooth, Sound | Check interfaces, DNS and VPN profiles, change DNS provider, connect devices, select audio devices or use the Control Center mixer. VPN creation and hotspot management remain with the system tools. |
| Manage power and privacy | Energy, Lock Screen, Notifications, Capture & Sharing | Set idle timers, suspend, screen saver, supported battery limits, notification privacy, Focus and recording. Capture actions use Omarchy. |
| Choose software | Default Apps, Plugins, Login Items, Apps & Software | Change installed handlers, view plugins, edit startup files, use native package and plugin management. |
| Maintain a system | Hardware, Drivers & Firmware, Storage, Services, Software Update | Review hardware, drivers, partitions, mounts, kernel, channel and units. Personal services with user-owned unit files support start and stop. System services, firmware, kernel and snapshot changes use external tools. |
| Manage identity | Users & Accounts, Privacy & Security, Language & Region | Review accounts, groups, locale, time zone and security status. Use Omarchy for authentication, fingerprint, FIDO2, SSH and regional setup. |
| Automate | Hooks, AI & Agents, System Behavior | Review and edit hook files, choose an installed agent, copy optional MCP configuration, manage crash capture and theme sync. |
| Save or transfer | General, Transfer Settings, Customize, Diagnostics | Save profiles, undo recorded Cove changes, copy a Markdown summary, export or import a Cove JSON draft and run compatibility checks. Review exported files privately. |
| Find other actions | Omarchy | Filter the installed submenu index by group, action label or route. Native conditions can hide individual items. This directory covers stock menu groups, excluding custom extensions. |

The default installation runs no agent server. **AI & Agents → Copy read-only MCP configuration** copies a JSON snippet for clients that support stdio MCP. Merge only the Cove entry into a trusted client. Remove that entry to disable it. The two tools return scalar appearance and idle choices, or installed menu group titles. Neither tool can apply changes. No service is registered and no agent history or credentials are read.

## Scope

Cove has its own interface and data adapters. It does not import Atmos configuration or run its backend. Native setup flows still handle privileged changes. The health page is an on-demand snapshot. There is no persistent threshold alarm service, raw partition editor or cross-client MCP installer. See [testing](testing.md) for field checks and [recovery](release.md#recovery) before removing the plugin.

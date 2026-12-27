<p align="center"><img src="assets/cove.svg" width="92" alt="Cove wave"></p>

# Cove for Omarchy

A glass Dock, Control Center and System Settings for Omarchy. Switch between light and dark, keep your workspace layout and return to the stock desktop whenever you like.

**0.23.2 beta** · Tested on Omarchy 4.6.3 · [Install](#install) · [User guide](docs/guide.md) · [Changes](CHANGELOG.md)

[![Dock magnification, Control Center Activity and switching from dark to light](media/cove.gif)](media/cove.mp4)

[Watch the desktop demo in 60 fps](media/cove.mp4) · 10 seconds · Silent

## System Settings

Open About, go Back to General and try a new wallpaper before applying it.

[![Navigating General, returning from About and applying the Lake wallpaper](media/settings.gif)](media/settings.mp4)

[Watch the Settings demo in 60 fps](media/settings.mp4) · 10 seconds · Silent

Both demos use Cove’s QML in an isolated session with sample data, a staged menu bar and a scripted pointer. They show the design and interactions. [Performance measurements](docs/testing.md) are separate.

## Screenshots

| Light | Dark |
| --- | --- |
| [![Cove desktop in light mode](media/light.jpg)](media/light.jpg) | [![Cove desktop in dark mode](media/dark.jpg)](media/dark.jpg) |

### Control Center, Sound and Activity

![Control Center, sound mixer and Activity with a sample clipboard entry](media/controls.png)

### General

![General with a sample machine in the isolated Settings preview](media/general.png)

Press **Ctrl+F** and type “Default Apps” to choose a browser. Use **Diagnostics → Activity Monitor** for live usage. Read [the settings guide](docs/settings.md) for controls, previews and undo.

## What changes

- Hover over a running app and enter its preview. Click to focus or drag toward the left or right edge of the card to send the window to the adjacent numbered desktop. Matching media apps get playback controls.
- **Control Center → Activity** shows timed Focus, media, upcoming events and recording status. Add text to a temporary shelf or drop local files onto it. Cove reads the clipboard only when you choose **Add clipboard**.
- Drag apps to reorder them. After removing a pin, hover over the two-second Undo button to keep it available. The Dock shows extra windows on the current workspace by default. Choose all workspaces in Desktop & Dock.
- Turn on **Privacy & Security → Presentation mode** before sharing to hide Cove window previews, notification content and personal widgets. Other apps and native banners have separate controls.
- Open **System Settings → Menu Bar** to mix tray apps, widgets and system controls. Pin, hide or move an icon to either end. Choose **Frosted** for blur behind the top bar.
- Open **Control Center → Sound** for individual playback volume, mute and device switching. Use the main panel for display, Focus, recording and reminders. Select the clock for grouped notifications.
- Choose six original 4K wallpapers, set up desktop widgets and save profiles. Weather is optional and contacts an external service when enabled.
- Keep **Super+Space** for Omarchy’s menu. Cove supplies theme colors. Omarchy owns search, actions and updates.

## Install

Cove uses Omarchy’s Quickshell, Hyprland, Python 3, ImageMagick, GIO and xdg-mime. Read the [compatibility notes](docs/release.md) first. Use the standard Omarchy bar, a local background and regular shell.json and hyprland.lua files. Review any plugin before installing it. A plugin runs with your user permissions.

For a new installation, use Omarchy’s plugin manager in an unlocked session. Choose **Left** for the bar widget.

```bash
omarchy plugin add https://github.com/vahiidl/omarchy-cove.git --enable
```

Alternatively, download the [published 0.22.0 archive and checksum](https://github.com/vahiidl/omarchy-cove/releases/tag/v0.22.0), verify the archive, and run the following from the extracted folder for a manual installation.

```bash
python3 -B tools/manage.py install
```

The manual helper checks compatibility, installs the plugin and enables its bar widget. Use only one installation method. Select **Set up Cove** to review the desktop. **Apply Cove** backs up settings and changes the bar, Dock, theme, window styling and supported shortcuts including Alt+Tab. Keep workspace layout is on by default. You can also keep your wallpaper. The installer refuses an existing plugin. See [updates](docs/release.md#updates) for that case.

## Return to Omarchy

Open **System Settings → Diagnostics → Backups & Recovery → Return to Omarchy**, then select **Restore Omarchy**. If the bar fails, see [recovery](docs/release.md#recovery). After restoration, remove the disabled plugin with `omarchy plugin remove vahid.cove`. Keep your private backup until you have checked your desktop.

## Help improve Cove

Read the [contribution guide](CONTRIBUTING.md) or [report a security issue privately](SECURITY.md). See the [remaining work](docs/roadmap.md), [test results and hardware checklist](docs/testing.md) and [ownership guide](docs/live.md). For missing text, start with the [font check](docs/guide.md#missing-text-in-apps). Report what happened, your versions, scale and a short reproduction. Keep screenshots and logs free of private information.

Cove’s original work is [0BSD](LICENSE). Use, copy, modify or redistribute it without giving credit. The [two California photographs](docs/artwork.md) retain their separate CC BY-SA 3.0 terms. This is an independent community project. [Atmos](https://github.com/csfh/atmos) inspired the breadth of System Settings. Cove uses its own implementation and artwork.

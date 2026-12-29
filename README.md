# Cove for Omarchy

Cove adds a macOS-inspired Dock, menu bar, Control Center and System Settings to Omarchy. **Super+Space** still opens Omarchy’s launcher.

**0.24.5 beta** · Tested on Omarchy 4.6.3 · [Install](#install) · [Update](docs/release.md#updates) · [User guide](docs/guide.md) · [Changelog](CHANGELOG.md)

[![Hovering over the Dock, opening Control Center and switching to light mode](media/cove.gif)](media/cove.mp4)

[Desktop video](media/cove.mp4) · [System Settings video](media/settings.mp4) · 10 seconds each, silent, 60 fps

[![Opening About, returning to General and choosing a wallpaper](media/settings.gif)](media/settings.mp4)

| Light | Dark |
| --- | --- |
| [![Light desktop](media/light.jpg)](media/light.jpg) | [![Dark desktop](media/dark.jpg)](media/dark.jpg) |

The demos use sample data and a scripted pointer. [See Control Center](media/controls.png) or [open the General settings screenshot](media/general.png).

## Install

Start with the standard Omarchy bar, a local wallpaper and regular `shell.json` and `hyprland.lua` files. [Check compatibility](docs/release.md#compatibility) if you’ve customized your shell. Plugins run with your user permissions.

```bash
omarchy plugin add https://github.com/vahiidl/omarchy-cove.git --enable
```

1. Choose **Left** for the bar widget.
2. Open **Set up Cove**. Review the theme, wallpaper, Dock and shortcuts, including **Alt+Tab**. Cove keeps your workspace layout by default.
3. Choose **Apply Cove** to back up your settings and switch desktops.

Already installed? Follow the [update instructions](docs/release.md#updates).

## Try it

- Drag Dock icons to reorder them. Hover over an app to pick a window. **Desktop & Dock** controls whether windows from other workspaces appear.
- Open **Menu Bar** to pin, hide or reorder tray apps and system controls. Click the clock for grouped notifications.
- Choose **Control Center → Sound** to adjust one app’s volume. Open **Activity** for timers, upcoming events and the temporary file shelf.
- Choose **Wallpaper → Follow Appearance** to switch between Arc Light and Arc Dark. Each has a short intro that respects Omarchy’s animation settings.

## Return to Omarchy

In **System Settings → Diagnostics → Backups & Recovery**, choose **Return to Omarchy**, then **Restore Omarchy**. Check your restored desktop before removing the plugin with `omarchy plugin remove vahid.cove`.

If setup was interrupted or the bar won’t open, follow [terminal recovery](docs/release.md#recovery).

[Settings guide](docs/settings.md) · [Optional Blood build](docs/blood.md) · [Testing](docs/testing.md) · [Contributing](CONTRIBUTING.md) · [Security](SECURITY.md)

Cove’s original work is [0BSD](LICENSE). The [two California photographs](docs/artwork.md) are CC BY-SA 3.0. [Atmos](https://github.com/csfh/atmos) inspired the range of settings.

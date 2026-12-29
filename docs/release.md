# Installing and recovering Cove

## Compatibility

This beta targets the standard Omarchy 4.6 bar and Lua Hyprland. The lab used Omarchy 4.6.3-1, Quickshell 0.3.2, Qt 6.12.1 and Hyprland 0.57.2 tools. Other versions need review. No system files are patched. Alongside Python 3, the preflight checks desktop helpers, ImageMagick, GIO, xdg-mime, the Omarchy font, tray and workspace components, local background, shell layout and shortcut ownership. A running session and standard user paths are required. Symlinked shell.json or hyprland.lua and a replacement bar are unsupported.

From a trusted unpacked archive, first verify its checksum against a trusted copy. Run `python3 -B cove.py doctor` for a read-only report. Missing optional helpers can affect thumbnails, browser and terminal integration. Resolve incompatible bindings yourself. Keep Super+Space on Omarchy. Setup leaves font repair opt-in.

## First use

Run `python3 -B tools/manage.py install` from the plugin folder. This validates a staged copy, registers it through the native shell and enables the left widget. If registration alone failed, use `omarchy-shell shell rescanPlugins` and `omarchy plugin enable vahid.cove --section left` once the shell works. Review **Set up Cove** before applying. Closing setup leaves the widget available. If activation never ran, disable the widget with `omarchy plugin disable vahid.cove`.

For a Git-managed installation, use `omarchy plugin add https://github.com/vahiidl/omarchy-cove.git --enable` with left placement. The local tarball has no remote or automatic updater.

## Updates

For an unmodified manual 0.18.1, 0.19.0, 0.20.0, 0.20.1, 0.21.0, 0.22.0, 0.23.0, 0.23.1, the initial 0.23.2 runtime, the local 0.24.0 Blood build or 0.24.1–0.24.3 (portable or local Blood), verify and unpack the new archive separately. While unlocked, run `python3 -B tools/manage.py update-local` in the new folder. It compares all old files against the known release, validates the incoming tree, saves a private backup, then exchanges the folders atomically and migrates an active installation. After success run `omarchy restart shell`. Keep the backup until you have checked your desktop.

An interrupted update leaves a marker at ~/.local/state/omarchy/cove-update-pending.json. Keep it with the matching before-cove-update-* folder. For a manual release run `python3 -B tools/manage.py resume` from the same unpacked folder. For a native checkout run it from the installed checkout. Resume checks the current files and uses current preferences. If the original version is still present, resume clears the marker and you can retry the update. If unexpected files or edits are reported, compare them privately before retrying. Never overwrite newer configuration with the snapshot.

- For an installed Git-managed checkout use `python3 -B ~/.config/omarchy/plugins/vahid.cove/tools/manage.py update`. The helper checks the working tree and compatibility, saves a private snapshot under ~/.local/state/omarchy/before-cove-update-*, then invokes the interactive native updater. Inspect the diff. Declining or having no new revision skips migration. On a changed revision the helper checks compatibility again and runs `upgrade` only for an active desktop. A failed migration can leave the new plugin installed. Preserve the printed backup path.
- For an older manual installation, keep a private copy of the complete plugin, ~/.local/state/omarchy/cove, ~/.config/omarchy/shell.json, ~/.config/hypr/hyprland.lua and both ~/.config/omarchy/themes/cove-* folders. Check the existing and incoming versions with `doctor` where available. Validate the incoming folder with `omarchy plugin validate .`. Keep the old folder outside the plugin directory before placing the validated replacement at ~/.config/omarchy/plugins/vahid.cove. Never overlay unknown edits. Run `python3 -B ~/.config/omarchy/plugins/vahid.cove/cove.py upgrade` if desktop mode was active. Restart the shell while unlocked. A fresh activation can change your layout, so do not use enable to upgrade.
- Only exact older Cove prints are eligible for replacement. Keep personal art under ~/.config/omarchy/backgrounds. On conflicts, compare the affected settings against your private backup. A version rollback must preserve subsequent edits and use a matching installation record. Keep backups off public issue threads.

## Recovery

Prefer **System Settings → Diagnostics → Backups & Recovery → Return to Omarchy → Restore Omarchy**. From a terminal with working shell IPC, use `python3 -B ~/.config/omarchy/plugins/vahid.cove/cove.py deactivate` instead. This restores saved settings and disables the widget. Confirm the shortcuts, workspace layout, background, bar and Dock. Application data, Trash and private backups remain yours.

If setup was interrupted or the plugin prevents the shell from loading, open a terminal in the unlocked Hyprland session. Keep the installed version, its private backup and `~/.local/state/omarchy/cove/live.json` together. With an active record or a pending first activation from 0.24.3 onward, run the following.

```bash
python3 -B ~/.config/omarchy/plugins/vahid.cove/cove.py recover &&
  omarchy restart shell
```

If recovery stops, repeat the command. From 0.24.4, setup records all proposed workspace files before applying them. Recovery checks the result before clearing the pending record. Keep the same state directory throughout setup and recovery.

If an older 0.24.3 setup left unrecorded numbered workspace files, compare them with the layouts in the private setup backup named in `live.json`. Move the unrecorded numbered files to a separate private folder, retry recovery and put back any personal overrides you want to keep. Preserve the originals until you have checked your desktop. Older interrupted installations with an empty record have no saved intent. Compare their private snapshot manually before making changes.

This path bypasses shell reload IPC for the managed configuration, restores the original bar and disables Cove. If an ownership check fails, keep the installation and live.json together. Compare the marked Lua section and bar entries with the original snapshot before proceeding. Never reset user configuration or remove a plugin still referenced by Lua. If the desktop is already restored but disabling failed, run `omarchy plugin disable vahid.cove`.

After a successful restore, use `omarchy plugin remove vahid.cove`. See [resource cleanup and data ownership](live.md) for private files and optional features. Keep the two [photo notices](artwork.md) with redistributed images.

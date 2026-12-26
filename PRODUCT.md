# Product brief

Build one community-shareable Omarchy plugin for daily personal use. Keep the existing Omarchy system and workflows. Give the desktop the look and feel of **macOS 27 Golden Gate only**. The requested quality bar is 1:1 visual and interaction parity. Document concrete platform gaps honestly.

## Desktop behavior

The user wants macOS 27 interaction parity across the desktop. Match the default workflow, window management, keyboard and trackpad gestures, menu behavior, transitions, focus and recovery alongside the visuals. Validate each feature by exercising the workflow.

Cove should open on a single desktop without a fixed five-workspace strip. Reveal Spaces in Mission Control and let people add, switch, move windows and remove desktops on demand. When integrating with Hyprland, preserve populated workspaces, existing bindings and the original Omarchy layout. A migration must keep every existing window reachable. Never delete existing workspaces to make the bar look empty.

The next behavior checks include floating and overlapping windows, app switching, minimize and restore, full-screen Spaces, Split View, the active app menu, running and pinned Dock apps, the native Omarchy menu on Super+Space, Control Center and gesture navigation. Record Linux or application-specific limits beside the affected behavior.

## Requested experience

- One coherent install, one graphical System Settings experience. Allow users to turn individual features off and keep their preferred Omarchy equivalents.
- Cover icons, colors, wallpaper, menu bar, dock, widgets, window appearance and behavior. Include size controls, icon and widget styles, scrollbar visibility, mouse settings and scroll direction. Use Golden Gate System Settings as the inventory for further controls.
- Preserve reliability and speed. Avoid idle polling, expensive effects, extra persistent processes and destructive config rewrites. Make changes reversible and test recovery before daily use.
- Create original code, icons and wallpapers. Learn from the [Omarchy plugin catalog](https://plugins.omarchy.org/index.html?compat=ready&q=mac&sort=updated) without copying. No collection of other plugins or repackaged Apple assets.
- Provide documentation that a new user and their Omarchy agent can follow to install, customize, troubleshoot and remove the plugin.
- Compare real captures against the user's [Golden Gate screenshot library](https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/). The user also offered their MacBook for visual comparison. No connection has been established or used.

## Product decisions still open

Cove, the plugin ID, the Python helper, a separate opt-in bar layout and the initial feature order are working choices. The user approved local installation and activation. Licensing and publication remain undecided. Preserve existing widgets in a recoverable layout. Decide how to expose them in the new bar during implementation.

## Scope of a control

Be explicit about what a setting changes. Track plugin-only preferences, compositor settings, Omarchy themes and toolkit settings separately. For instance, hiding a Qt Quick scrollbar in Cove does not establish that GTK, Qt, browser and Electron applications all follow it. Inventory support and document exceptions. Do not show inert settings as working.

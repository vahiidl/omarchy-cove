# Working on Cove

Read README.md, PRODUCT.md, DESIGN.md and docs/handoff.md before implementing. The current target is **macOS 27 Golden Gate only**. Earlier design targets are superseded.

- Use the installed Omarchy plugin and theme skills. Check the installed Omarchy APIs and version before relying on them. Use `rtk` for supported commands and direct commands for exact output. Keep replies concise.
- Work from scratch. Community plugins are feature references only. Never copy their code, artwork or UI assets. Use the user's 512 Pixels link for visual comparison. Keep third-party screenshots out of release artifacts.
- Keep this a single installable Omarchy plugin. Preserve user configuration, keybindings, existing plugins and the stock desktop as a working fallback. Do not edit packaged files in /usr/share/omarchy.
- Develop in this directory. Test writes with a temporary HOME and fake Omarchy and Hyprland commands. A temporary HOME alone does not isolate a live compositor. Never point tests at the user's running shell for changes.
- Preview without installing. Ask before changing the live desktop or publishing, committing or pushing. Never reset user configuration to defaults for rollback.
- Audit real rendered QML against Golden Gate. Fix discrepancies and repeat. Distinguish visually verified behavior, mock data, untested paths and known limitations.
- Keep instructions usable by future Omarchy agents. Document ownership, data flow, safe customization examples, test commands, recovery and uninstall as each feature lands.

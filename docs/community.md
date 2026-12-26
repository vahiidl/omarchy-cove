# Community beta materials

Marketplace draft for [vahiidl/omarchy-cove](https://github.com/vahiidl/omarchy-cove). Verify the [marketplace submission guide](https://plugins.omarchy.org/publish.html) and [repository checklist](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SUBMISSION.md) when preparing an actual submission.
Suggested listing category **Desktop**. Suggested tags **bar**, **quickshell** and **workspaces**. The stable plugin ID is `vahid.cove`. Before filing, check the exact main revision, confirm all checklist statements with the owner and show them the final issue for approval.

**Maintainer notes**

The left widget opens setup and checks compatibility. Activating desktop mode requires a separate click. The adapter backs up user settings before applying changes to shell.json, Hyprland Lua and theme selection. The stock launcher stays in place. The service uses desktop IPC, window metadata and optional window previews. Weather is opt-in. The return action restores the saved desktop and disables the widget.

## Suggested announcement

**Cove 0.22 beta for Omarchy**

Cove adds a glass Dock with draggable pins and workspace-aware windows, a Control Center, and a Settings window with light and dark themes. Super+Space still opens Omarchy’s menu. You can preview the desktop, keep your layout and wallpaper, and restore your original settings.

I’m looking for feedback from people using Omarchy 4.6 on laptops, mixed-scale monitors and different graphics drivers. Please start on a test desktop. Check setup and restoration, then try your usual apps, sleep and external screens. Include your versions, scale and steps if anything looks wrong. Crop out private details.

The original code and artwork are free to use and copy under 0BSD. Two photographs have separate credits in the artwork guide.

## Pilot plan

Use the beta report form for a small opt-in round after outreach is approved. Seek one laptop with an external screen, a mixed-refresh workstation and a stock single-screen setup. Include Intel, AMD and NVIDIA where possible. Record the original bar, pins and bindings privately. Check cancellation, activation, screen sharing with dummy content, suspend, updates and restoration. One report per configuration should distinguish passed, failed and skipped cases. Stop the rollout for lost settings, unreadable text, exposed personal content or a broken stock fallback. Re-run each failure on the same setup before closing it.

## Maintainer checklist

- Run [the test matrix](testing.md), verify the hashes from two fresh builds, test a new user and restore on a separate machine, and record outstanding hardware gaps.
- Review the extracted source tree including dotfiles. Keep the root manifest, LICENSE, README and preview.gif together. Leave private settings, captures, release archives, credentials and reference images out.
- After authorization, put the source in a dedicated repository with the plugin at its root. Verify the actual URL and native installation before adding it to the announcement.
- Confirm the current category and tags in the submission form. Link the demo and compatibility notes. Request review of a specific tested revision. Do not claim marketplace acceptance until reviewers confirm it.

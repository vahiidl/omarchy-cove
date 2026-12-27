# Community beta materials

## Marketplace submission

[Open the prefilled submission form](https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=submit-plugin.yml&title=%5BPlugin%5D%3A%20Cove&repository=https%3A%2F%2Fgithub.com%2Fvahiidl%2Fomarchy-cove&category=Desktop&tags=Bar%2CQuickshell%2CWorkspaces&notes=Cove%20adds%20a%20Dock%2C%20Control%20Center%20and%20System%20Settings%20for%20Omarchy%204.6.3.%20Choose%20Left%20for%20the%20bar%20widget.%20Desktop%20changes%20require%20a%20separate%20Apply%20step%20that%20backs%20up%20the%20current%20setup.%20Cove%20uses%20Python%20helpers%2C%20Hyprland%20and%20Omarchy%20commands.%20Restore%20from%20Diagnostics%20%E2%86%92%20Backups%20%26%20Recovery%20before%20removing%20the%20plugin.%20See%20docs%2Frelease.md%20for%20dependencies%20and%20recovery%2C%20and%20docs%2Fartwork.md%20for%20image%20credits.%20The%20previews%20use%20staged%20data.). Check the fields against this draft. Leave the optional tag suggestion empty.

| Field | Entry |
| --- | --- |
| Title | `[Plugin]: Cove` |
| Repository | [https://github.com/vahiidl/omarchy-cove](https://github.com/vahiidl/omarchy-cove) |
| Category | Desktop |
| Tags | Bar, Quickshell, Workspaces |
| Plugin ID | `vahid.cove` |

### Maintainer notes

Cove adds a Dock, Control Center and System Settings for Omarchy 4.6.3. Choose Left for the bar widget. Desktop changes require a separate Apply step that backs up the current setup. Cove uses Python helpers, Hyprland and Omarchy commands. Restore from Diagnostics → Backups & Recovery before removing the plugin. See docs/release.md for dependencies and recovery, and docs/artwork.md for image credits. The previews use staged data.

### Owner review

Review all five statements in the [official issue form](https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=submit-plugin.yml). Confirm rights to submit the plugin and its previews, and check the remaining statements about documentation, licensing, consent and the scope of review. Submit only when every statement is true.

Use [Build & Publish](https://plugins.omarchy.org/publish.html) to check the public repository. Once submitted, follow the validation and baseline reports on the original issue. Fix problems there and edit the issue to run validation again. Maintainers review a specific revision. Keep main stable during review. For subsequent versions use [Plugin verification](https://github.com/omacom/omarchy-plugin-marketplace/issues/new?template=verify-plugin.yml) with the full commit ID. See the [submission guide](https://github.com/omacom/omarchy-plugin-marketplace/blob/main/SUBMISSION.md) for the current process.

## Suggested announcement

**Cove 0.23 beta for Omarchy**

Cove adds a glass Dock with draggable pins and workspace-aware windows, a Control Center, and a Settings window with light and dark themes. Super+Space still opens Omarchy’s menu. You can preview the desktop, keep your layout and wallpaper, and restore your original settings.

I’m looking for feedback from people using Omarchy 4.6 on laptops, mixed-scale monitors and different graphics drivers. Please start on a test desktop. Check setup and restoration, then try your usual apps, sleep and external screens. Include your versions, scale and steps if anything looks wrong. Crop out private details.

The original code and artwork are free to use and copy under 0BSD. Two photographs have separate credits in the artwork guide.

## Pilot plan

Use the beta report form for a small opt-in round after outreach is approved. Seek one laptop with an external screen, a mixed-refresh workstation and a stock single-screen setup. Include Intel, AMD and NVIDIA where possible. Record the original bar, pins and bindings privately. Check cancellation, activation, screen sharing with dummy content, suspend, updates and restoration. One report per configuration should distinguish passed, failed and skipped cases. Stop the rollout for lost settings, unreadable text, exposed personal content or a broken stock fallback. Re-run each failure on the same setup before closing it.

## Maintainer checklist

- Run [the test matrix](testing.md), verify the hashes from two fresh builds, test a new user and restore on a separate machine, and record outstanding hardware gaps.
- Review the extracted source tree including dotfiles. Keep the root manifest, LICENSE, README and preview.gif together. Leave private settings, captures, release archives, credentials and reference images out.
- Check the main branch and verify native installation from the repository before posting an announcement.
- Confirm the current category and tags in the submission form. Link the demo and compatibility notes. Request review of a specific tested revision. Do not claim marketplace acceptance until reviewers confirm it.

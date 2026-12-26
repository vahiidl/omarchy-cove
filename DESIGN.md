# Golden Gate visual audit

Use the [512 Pixels macOS 27 Golden Gate library](https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/) supplied by the user. We inspected its desktop, appearance, dark icon style, dock, menu bar, wallpaper, mouse and trackpad screenshots. See the [first rendered audit](docs/audit.md) for measurements and discrepancies.

## Reference views

These links are for inspection. Keep them outside the distributed plugin. The scaled screenshots are small. Follow the library's full-size links for pixel comparisons.

| Reference | Details to reproduce and verify |
| --- | --- |
| [Desktop](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Desktop.png) | Clear top bar, emphasized active app, compact right-side status controls, upper-left widgets, low centered glass dock. Gold, ivory, bronze and slate curves in the default wallpaper. |
| [Appearance](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Settings-Appearance.png) | Three illustrated appearance choices ordered Light, Dark, Auto. Interactive Liquid Glass preview with a continuous slider. Accent swatches, highlight color, four icon styles and folder color. |
| [Dark icon style](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Apperance-Style-Dark.png) | The light window can coexist with dark icons. Check sidebar, dock and widget treatments together. Test Default, Dark, Clear and Tinted independently of appearance. |
| [Desktop & Dock](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Settings-Desktop-Dock.png) | Adjacent size and magnification sliders, position, auto-hide, launch animation and running indicators. |
| [Menu Bar](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Settings-Menu-Bar.png) | Visibility and background, control list, clock options. Preserve access to Omarchy shortcuts and panels. |
| [Wallpaper](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Settings-Wallpaper.png) | Current image preview, per-appearance choices, thumbnail groups and personal pictures. |
| [Mouse](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Settings-Mouse.png) | Device and demonstration side by side, segmented tabs, tracking slider, natural scrolling with explanatory text, secondary click. |
| [Trackpad](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Settings-Trackpad.png) | Separate point and click, scroll and zoom, gestures. Keep mouse and touchpad scrolling independent. |

Also consult Apple's [Appearance settings](https://support.apple.com/en-mt/guide/mac-help/mchlp1225/27/mac/27) and [Mouse settings](https://support.apple.com/guide/mac-help/change-mouse-settings-mh29222/mac) for behavior.

## Measurements and audit method

In the small 511 × 481 Appearance reference the window spans about 443 × 414, with a 139-wide sidebar. Start near 704 × 658 logical pixels with a 220-wide sidebar, then calibrate against the full image and actual display scaling. The sidebar fills the left edge. Traffic lights sit above search. Use colored rounded glyph tiles, a blue selected row, quiet gray groups, fine separators and a white content pane. Use functional navigation and window controls. Try locally installed Adwaita Sans and compare metrics. Respect Omarchy reduced motion.

1. Capture the actual QML with deterministic sample data. Match reference crop, scale, selection, wallpaper and focus. Compare full windows and enlarged controls side by side.
2. Check sidebar proportions, title alignment, typography, spacing, radius, icon optical weight, contrast, slider range and glass readability. Audit hover, press, keyboard focus, motion, scrolling and resizing.
3. Check light and dark windows with each icon style. Verify narrow screens, fractional scaling and multiple monitors. Reserve space through loading and errors.
4. Save original Cove captures and a discrepancy log. Fix issues and recapture. Record remaining differences with evidence. A mockup alone cannot demonstrate parity.

Use assets/arc-light.png and assets/arc-dark.png for the default appearance pair. Keep Gold, Lake and Coast as fixed choices. No third-party screenshot belongs in the runtime assets.

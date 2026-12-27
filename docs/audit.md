# Golden Gate visual audit

## 0.23 System Settings

Compared the 752 × 720 offscreen window with the [Golden Gate General reference](https://media.512pixels.net/downloads/macos-screenshots/27/27-Golden-Gate-Settings-General.png). The 226 px sidebar groups related sections with 12 px gaps. General uses 45 px rows, 22 px glyphs, inset dividers and a computer preview. It keeps details inline and omits the Apple account and services. The second pass fixed controls opening below the fold, low compact picker contrast, duplicate icon choices and empty profile actions. [General](../media/general.png) uses staged computer data. Fonts, icons and hardware differ from macOS.

## 0.22 beta

Reviewed the private Settings directory, resource graphs, sample app choices, Control Center, Sound and Activity pages. Fixed navigation retaining a previous tab and the sidebar failing to reveal the active page. The gallery uses original wallpaper, status art and staged data. See the [glass panels](../media/controls.png).

## 0.18 beta

Compared the [512 Pixels Golden Gate reference](https://512pixels.net/projects/aqua-screenshot-library/macos-27-golden-gate/) with the [light](../media/light.jpg) and [dark](../media/dark.jpg) gallery and rendered UI captures. Keep the third-party references outside the project.

| Surface | Observed in the lab | Still needs a real desktop |
| --- | --- | --- |
| Dock | Rounded glass shelf, divider, running tiles and original icons. The real pointer harness exercised right-click, drag, Trash and Downloads with stable geometry. The sample shelf is shorter than the reference because it contains fewer apps. | Compositor blur and focus after dismissing menus on Hyprland |
| Menu bar | Compact symbols and original notification controls. Rapid layout switching preserved the three tested bar fills. The gallery uses a sample bar. | Real tray density and icons supplied by applications |
| Settings | Seven real Settings pages have versioned 752 × 720 comparison images. The first gallery pass showed a mismatched wallpaper title. The revised pass shows Arc with the matching image. Inactive traffic lights are gray. | Decoration rounding, shadows, text on other font installations |
| Control Center | Rounded groups, icon shortcuts and separate unavailable device labels. No hardware was connected in the gallery. | Bluetooth battery data, sound routing and actual capture actions |
| Wallpaper | Six new 3840 × 2160 compositions. Arc uses curved bands in warm and cool palettes. They differ in color and fold density from the reference. | Crop on ultrawide and rotated displays |
| Setup | The 680 × 706 preview fits the 1024 × 768 private output. The Apply and Restore controls sent the expected requests to a disposable helper. | Long translations and laptop scaling |

Reproduce the captures with [the test instructions](testing.md). The visual checks cover layout and image differences. They cannot verify GPU behavior or application-specific title bars.

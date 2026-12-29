# Wallpaper provenance

## California photographs

The following two JPEGs are distributed unchanged, with their own [CC BY-SA 3.0 license](https://creativecommons.org/licenses/by-sa/3.0/). They appear under California in the library. Source links include metadata and the full license notices.

- [Coast of Point Reyes (TK31)](https://commons.wikimedia.org/wiki/File:Coast_of_Point_Reyes_(TK31).JPG) by Tobias Kleinlercher / Wikipedia, 2016, CC BY-SA 3.0. Saved as assets/california/Point-Reyes.jpg at 5760 × 3840.
- [Tunnel View Yosemite August 2013 panorama](https://commons.wikimedia.org/wiki/File:Tunnel_View_Yosemite_August_2013_panorama.jpg) by King of Hearts / Wikimedia Commons / CC BY-SA 3.0, 2013. Saved as assets/california/Yosemite-Sunrise.jpg at 8000 × 3200.

## Cove originals

Arc Light, Arc Dark, Gold, Lake, Coast and Prism are original procedural illustrations rendered at 3840 × 2160. The source in `tools/art/wallpapers.mjs` draws vector curves and seeded landscapes. From the source tree, run `node tools/art/wallpapers.mjs` with librsvg available to regenerate the PNGs. The generator replaces the six source images. Review the results before packaging. The original wave logo, launcher art, status glyphs and illustrations share the project’s [0BSD license](../LICENSE).

The desktop and Settings videos and their animated previews show a staged session with Cove UI and artificial entries. The 18-second Cove reel uses music and transition effects generated with Sound. The Settings walkthrough is silent. No reference screenshots or user desktop captures are bundled. Applications, brand names and marks remain their owners’ property.

## Arc intros

Run `node tools/art/wallpapers.mjs --intros` with FFmpeg and librsvg to regenerate just the two silent clips in `assets/intros`. The layers come from the same vector artwork as the stills. Each clip ends at the original composition after 144 frames at 60 fps, rendered at 2560 × 1440. Omarchy then displays the 3840 × 2160 PNG.

## Wallpaper previews

The five JPEGs under `assets/previews` are small copies of Arc Light, Arc Dark, Gold, Lake and Coast. WallpaperChoices.qml uses them for the preset grid. Applying an image still uses the original 4K PNG. Regenerate them from the project root after changing those originals.

```bash
for name in arc-light arc-dark gold lake coast; do
    magick "assets/$name.png" -thumbnail 512x288 -strip -quality 91 "assets/previews/$name.jpg"
done
```

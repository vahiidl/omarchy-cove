"""Build and validate a reproducible local release candidate."""
from pathlib import Path
import argparse
import gzip
import hashlib
import io
import json
import re
import subprocess
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]
FILES = """manifest.json LICENSE CONTRIBUTING.md SECURITY.md CHANGELOG.md docs/settings.md media/general.png docs/guide.md docs/testing.md docs/blood.md docs/roadmap.md tools/profile.py tools/manage.py tools/package.py Welcome.qml assets/cove.svg media/controls.png media/dark.jpg media/light.jpg media/cove.mp4 media/cove.gif preview.gif preview.jpg media/settings.mp4 media/settings.gif README.md docs/live.md docs/release.md docs/artwork.md
StatusBar.qml KeyboardMenu.qml ui/Keymap.js PanelHost.qml GlassPanel.qml BlurState.qml CaptureState.qml DesktopFiles.qml Dashboard.qml Stage.qml Apps.qml Studio.qml Widgets.qml FileStack.qml ui/FileSymbol.qml Overview.qml ControlCenter.qml Cove.qml Devices.qml DeviceControls.qml Dock.qml DockOrder.qml Motion.qml StatusIcons.qml Switcher.qml Wallpapers.qml
appmenu.py studio.py build_tiles.py cove.py font_health.py settings_data.py switcher.lua titlebars.lua i18n/en.json i18n/nl.json i18n/de.json
assets/california/Point-Reyes.jpg assets/california/Yosemite-Sunrise.jpg
assets/intros/arc-dark.mp4 assets/intros/arc-light.mp4 assets/previews/arc-dark.jpg assets/previews/arc-light.jpg assets/previews/gold.jpg assets/previews/coast.jpg assets/previews/lake.jpg
assets/originals/prism.png assets/arc-light.png assets/arc-dark.png assets/coast.png assets/gold.png assets/lake.png assets/grid.svg
themes/cove-light/colors.toml themes/cove-light/shell.toml
themes/cove-dark/colors.toml themes/cove-dark/shell.toml
icons/folio.svg icons/foot.svg icons/omacalc.svg icons/omarchy-agent-codex.svg icons/omarchy-agent.svg
icons/omarchy-browser.svg icons/omarchy-terminal.svg icons/omawrite.svg icons/zen-browser.svg
agent_settings.py desktop_settings.py SystemHub.qml ui/Hubs.js ui/Backend.js ui/Review.js ui/Activity.qml ui/MenuEditor.qml ui/SoundPage.qml ui/MenuModel.js ui/WindowModel.js ui/StatusGlyph.qml ui/Clock.js ui/WallpaperChoices.qml ui/Adjust.qml ui/Advanced.qml ui/AppIcon.js ui/AppTile.qml ui/Appearance.qml
ui/CalendarCard.qml ui/CoveButton.qml ui/DesktopOptions.qml ui/DockGlass.qml ui/DockModel.js ui/DockTrack.qml
ui/Ink.qml ui/NoticeModel.js ui/NoticeTargets.js ui/NotificationCenter.qml ui/Photo.qml ui/Chevron.qml ui/Pointer.qml ui/Preferences.qml
ui/Picker.qml ui/RowScroll.qml ui/Setting.qml ui/Settings.qml ui/Spaces.qml ui/SwitchModel.js ui/SwitchView.qml
ui/SystemPanel.qml ui/Tile.qml ui/Windows.qml""".split()

SOURCE = """native/AGENTS.md native/.gitignore native/.gitattributes native/package.blood native/main.blood native/controls.blood native/devices.blood native/pages.blood native/monitor.blood native/status.blood native/files.blood native/agenda.blood native/dock.blood native/changes.blood
tools/build-native.sh tests/native.py tests/native-ui.sh AGENTS.md .gitignore PRODUCT.md DESIGN.md Preview.qml ui/Desktop.qml ui/MissionControl.qml docs/handoff.md docs/audit.md
docs/community.md tools/art/wallpapers.mjs tools/Showcase.qml tools/record.py .github/workflows/check.yml
.github/ISSUE_TEMPLATE/bug.yml .github/ISSUE_TEMPLATE/idea.yml""".split()
SOURCE += [f"tests/baselines/studio{i}.png" for i in range(7)]
SOURCE += """tests/release.sh tests/lock-smoke.sh tests/tst_picker.qml .github/ISSUE_TEMPLATE/beta.yml tests/glass-smoke.sh tests/icons-smoke.sh tests/mixer-smoke.sh tests/privacy-smoke.sh tests/hyprland-smoke.sh tests/switch-smoke.sh tests/switch-keys.py tests/nested-output.py tests/action-smoke.sh tests/bar-smoke.sh tests/bench.py tests/bench.sh tests/capture.qml tests/check.sh tests/context-smoke.sh tests/dock-pointer.py tests/dock-smoke.sh tests/launcher-smoke.sh tests/menu-smoke.sh tests/multi-smoke.sh tests/overview-smoke.sh tests/service-smoke.sh tests/settings-smoke.sh tests/settings-bench.sh tests/showcase.sh tests/test_desktop.py tests/test_fonts.py tests/test_system.py tests/tst_activity.qml tests/tst_dock.qml tests/tst_notifications.qml tests/tst_preview.qml tests/tst_scroll.qml tests/tst_switch.qml tests/tst_system.qml tests/tst_menu.qml tests/tst_windows.qml tests/visual.py tests/welcome-smoke.sh tests/windows-smoke.sh tests/test_release.py""".split()


def build(source=False):
    if "const useBlood = true" in (ROOT/"ui/Backend.js").read_text():
        raise ValueError("Create portable archives from the source checkout.")
    meta=json.loads((ROOT/"manifest.json").read_bytes())
    version=meta["version"]
    if not re.fullmatch(r"\d+\.\d+\.\d+",version) or meta["id"]!="vahid.cove":
        raise ValueError("Check plugin identity and version")
    files=FILES + (SOURCE if source else [])
    if len(set(files)) != len(files):
        raise ValueError('Duplicate release path')
    buf=io.BytesIO()
    with tempfile.TemporaryDirectory() as tmp:
        plugin=Path(tmp)/meta["id"]
        with gzip.GzipFile(fileobj=buf,mode="wb",mtime=0) as compressed, tarfile.open(
                fileobj=compressed,mode="w",format=tarfile.USTAR_FORMAT) as tar:
            for name in sorted(files):
                path=ROOT/name
                if path.resolve()!=path or not path.is_file():
                    raise ValueError(f"Missing file or symlink: {name}")
                data=path.read_bytes()
                # Tests legitimately reference their disposable runtime under /tmp.
                roots = rb"home|Users|tmp" if name in FILES else rb"home|Users"
                if path.suffix not in (".png",".jpg",".mp4",".gif") and re.search(
                        rb"/(?:" + roots + rb")/[^/\s]+/", data):
                    raise ValueError(f"Local path in {name}")
                copy=plugin/name
                copy.parent.mkdir(parents=True,exist_ok=True)
                copy.write_bytes(data)
                member=tarfile.TarInfo(meta["id"]+"/"+name)
                member.size=len(data)
                member.mode=0o755 if name.endswith(".sh") else 0o644
                tar.addfile(member,io.BytesIO(data))
        subprocess.run(["omarchy","plugin","validate",str(plugin)],check=True)
    dist=ROOT/"dist"
    dist.mkdir(exist_ok=True)
    suffix="-source" if source else ""
    out=dist/f"cove-{version}{suffix}.tar.gz"
    out.write_bytes(buf.getvalue())
    digest=hashlib.sha256(buf.getvalue()).hexdigest()
    out.with_suffix(".gz.sha256").write_text(f"{digest}  {out.name}\n")
    print(out,digest)

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source",action="store_true")
    build(parser.parse_args().source)

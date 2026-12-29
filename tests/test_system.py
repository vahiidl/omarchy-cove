import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch


sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import settings_data as data


class DesktopTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        spec = importlib.util.spec_from_file_location("cove", Path(__file__).resolve().parents[1] / "cove.py")
        self.c = c = importlib.util.module_from_spec(spec)
        with patch.dict(os.environ, HOME=tmp.name, XDG_CACHE_HOME="", XDG_STATE_HOME=""):
            spec.loader.exec_module(c)
        c.LAYOUT.mkdir(parents=True)
        (c.LAYOUT / "default.lua").write_text("dwindle")
        c.CURRENT.mkdir()
        (c.CURRENT / "theme.name").write_text("existing")
        self.wall = c.CURRENT / "original.png"
        self.wall.write_bytes(b"old photo")
        (c.CURRENT / "background").symlink_to(self.wall)
        c.CONFIG.mkdir(parents=True)
        c.HYPR.parent.mkdir()
        c.HYPR.write_bytes(b"-- user config\n")
        self.orig = {"bar":{"position":"top", "layout":{
            "left":[{"id":"omarchy.menu"},{"id":c.PLUGIN},{"id":"omarchy.workspaces"}],
            "right":[{"id":"extra","setting":123},{"id":"omarchy.tray","pinned":["example"]}],
            "center":[{"id":"omarchy.clock","format":"HH:mm"}]}},
            "dock":{"pinned":["example"]},"idle":{"lock":90}}
        c.SHELL.write_bytes(c.encode(self.orig))
        self.icons = "original"
        self.current = "dwindle"
        self.default = "dwindle"
        self.fail_reload = False
        self.enterContext(patch.object(data, "read", return_value=None))
        self.enterContext(patch.object(data, "CONFIG", c.CONFIG))
        self.enterContext(patch.object(data, "CURRENT", c.CURRENT))
        c.run = self.fake
        c.system_options = self.options

    def options(self):
        c = self.c
        data = c.HYPR.read_text().split(c.DOCK_RULE)[0]
        result = {}
        for key,(option,*bounds) in c.OPTIONS.items():
            field = "hl.config({ " + " = { ".join(option.split(":")) + " = "
            if field in data:
                result[key] = json.loads(data.split(field)[-1].split(" ")[0])
        return result

    def fake(self,*cmd,**env):
        c = self.c
        if cmd[:2] == ("omarchy","version"): return "4.6.1-1"
        if cmd[:3] == ("omarchy","plugin","disable"):
            self.disabled=cmd[-1]
            return ""
        if cmd[0] == "magick":
            Path(cmd[-1]).write_bytes(b"png")
            return ""
        if cmd[:2] == ("hyprctl","-j"):
            return '[""]'
        if cmd[0] == "hyprctl":
            subprocess.run(["luac","-p",str(c.HYPR)],check=True)
            return "ok"
        if cmd[0] == "omarchy-shell":
            if self.fail_reload:
                self.fail_reload = False
                raise RuntimeError("reload failed")
            return "ok"
        if cmd[:2] == ("omarchy","hyprland"):
            if len(cmd) == 5:
                return self.current if cmd[-1] == "current" else self.default
            if cmd[-2] == "toggle":
                self.current = cmd[-1]
                (c.LAYOUT / "1.lua").write_text(self.current)
                return ""
            self.default = cmd[-1]
            folder=Path(env.get("XDG_STATE_HOME", c.STATE.parent))/"omarchy/workspace-layouts"
            (folder/"default.lua").write_text(f'o.workspace_mode({{ default = "{self.default}" }})\n')
            for number in (2,4,6):
                (folder/f"{number}.lua").write_text(
                    f'o.workspace_mode({{ workspace = "{number}", mode = "dwindle" }})\n')
        elif cmd[1:3] == ("theme","set"):
            (c.CURRENT / "theme.name").write_text(cmd[3])
        elif cmd[1:3] == ("icons","set"):
            self.icons = cmd[3]
        elif cmd[1:3] == ("icons","current"):
            return self.icons
        elif cmd[1:3] == ("theme","bg"):
            self.wall = Path(cmd[-1])
            (c.CURRENT/"background").unlink()
            (c.CURRENT/"background").symlink_to(self.wall)
        elif cmd[-1] != "sync-glass":
            raise ValueError(cmd)
        return ""

    def restored(self):
        c = self.c
        self.assertEqual(self.icons,"original")
        self.assertEqual((c.CURRENT/"background").resolve(),c.CURRENT/"original.png")
        self.assertEqual(c.saved_modes(),{"default.lua":"dwindle"})
        self.assertEqual((c.CURRENT / "theme.name").read_text(),"existing")

    def test_manual_lifecycle(self):
        import shutil
        import tarfile
        sys.path.insert(0,str(self.c.ROOT/"tools"))
        import manage
        c=self.c
        target=c.CONFIG/"plugins"/c.PLUGIN
        self.enterContext(patch.multiple(manage,HOME=c.HOME,TARGET=target,STATE=c.STATE))
        interrupted=True
        def simulated(*args,**kwargs):
            nonlocal interrupted
            if args[-1]=="doctor":
                return json.dumps(c.main("doctor",{}))
            if args[-1]=="upgrade":
                if interrupted:
                    interrupted=False
                    raise InterruptedError()
                return c.main("upgrade",{})
            if args[:3]==("omarchy","plugin","validate"):
                self.assertEqual(json.loads((args[-1]/"manifest.json").read_bytes())["id"],c.PLUGIN)
                return
            self.assertIn(args[:3],[("omarchy-shell","shell","rescanPlugins"),("omarchy","plugin","enable")])
        self.enterContext(patch.object(manage,"run",simulated))
        shell=c.SHELL.read_bytes()
        manage.install()
        self.assertFalse(c.LIVE.exists())
        self.assertEqual(c.SHELL.read_bytes(),shell)
        previous=c.ROOT/"dist/cove-0.18.1.tar.gz"
        if previous.exists():
            import hashlib
            self.assertEqual(hashlib.sha256(previous.read_bytes()).hexdigest(),"20dac3b77096f22de18921a5d62ffded6a91f88724d4d19272fcae234ca20389")
            shutil.rmtree(target)
            with tarfile.open(previous) as archive:
                archive.extractall(target.parent,filter="data")
            self.assertIn(manage.fingerprint(target),manage.PREVIOUS)
        else:
            (target/"manifest.json").write_text(json.dumps({"id":c.PLUGIN,"version":"0.18.1"}))
            self.enterContext(patch.object(manage,"PREVIOUS",{manage.fingerprint(target)}))
        self.enterContext(patch.object(c,"ROOT",target))
        c.main("activate",{"keepLayout":True,"keepWallpaper":True})
        extra=target/"user-file"
        extra.write_text("custom")
        with self.assertRaises(ValueError): manage.update_local()
        extra.unlink()
        with self.assertRaises(InterruptedError): manage.update_local()
        self.assertTrue(manage.journal().exists())
        # Preserve subsequent edits in both the plugin and native config.
        latest=json.loads(c.SHELL.read_bytes())
        latest["dock"]["pinned"].append("after-interruption")
        c.SHELL.write_bytes(c.encode(latest))
        extra.write_text("later")
        with self.assertRaises(ValueError): manage.resume()
        self.assertEqual(extra.read_text(),"later")
        extra.unlink()
        manage.resume()
        self.assertFalse(manage.journal().exists())
        self.assertTrue(c.main("doctor",{})["active"])
        self.assertIn("after-interruption", json.loads(c.SHELL.read_bytes())["dock"]["pinned"])
        c.main("deactivate",{})
        self.assertEqual(self.disabled,c.PLUGIN)
        self.assertNotIn(c.PLUGIN,c.HYPR.read_text())
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n")
        shutil.rmtree(target)
        self.assertFalse(target.exists())
        self.restored()

    def test_first_run_and_return(self):
        c=self.c
        original=c.SHELL.read_bytes()
        self.assertTrue(c.main("doctor",{})["registered"])
        self.assertEqual(c.SHELL.read_bytes(),original)
        before=self.wall
        with self.assertRaises(ValueError): c.main("activate",{"keepLayout":1})
        c.main("activate",{"appearance":0,"keepLayout":True,"keepWallpaper":True})
        self.assertEqual(self.default,"dwindle")
        self.assertEqual(self.wall,before)
        self.assertEqual(c.main("status",{})["appearance"],0)
        c.main("deactivate",{})
        self.assertEqual(self.disabled,c.PLUGIN)
        self.restored()

    def test_recover_without_shell_ipc(self):
        c=self.c
        c.main("enable",{})
        self.fail_reload=True
        c.main("recover",{})
        self.assertTrue(self.fail_reload)
        recovered=json.loads(c.SHELL.read_bytes())
        self.assertIn(c.PLUGIN,recovered["disabledPlugins"])
        self.assertNotIn("omarchy.dock",recovered["disabledPlugins"])
        self.assertNotIn(c.PLUGIN,json.dumps(recovered["bar"]))
        self.assertEqual(recovered["dock"],self.orig["dock"])
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n")
        self.restored()

    def interrupt_write(self, action, path):
        # Stop a separate process immediately after the real atomic write.
        # No Python rollback or finally blocks run in the exiting child.
        c=self.c
        write=c.atomic
        def stop_after(dest,*args,**kwargs):
            write(dest,*args,**kwargs)
            if dest==path:
                os._exit(73)
        pid=os.fork()
        if pid==0:
            try:
                with patch.object(c,"atomic",stop_after):
                    c.main(action,{})
            finally:
                os._exit(1)
        self.assertEqual(os.waitstatus_to_exitcode(os.waitpid(pid,0)[1]),73)
        self.assertTrue(c.interrupted(json.loads(c.LIVE.read_bytes())))

    def recover_interruption(self):
        c=self.c
        pending=c.LIVE.read_bytes()
        for action in ("enable","activate","doctor","status"):
            with self.assertRaisesRegex(ValueError,"recover"):
                c.main(action,{})
        self.assertEqual(c.LIVE.read_bytes(),pending)
        self.fail_reload=True
        self.assertTrue(c.main("recover",{})["restartShell"])
        self.assertTrue(self.fail_reload, "Recovery must not require shell IPC")
        self.assertNotIn("activation",json.loads(c.LIVE.read_bytes()))
        self.assertFalse(json.loads(c.LIVE.read_bytes())["applied"])
        data=json.loads(c.SHELL.read_bytes())
        self.assertIn(c.PLUGIN,data["disabledPlugins"])
        self.assertNotIn("omarchy.dock",data["disabledPlugins"])
        self.assertNotIn(c.PLUGIN,json.dumps(data["bar"]))
        self.assertEqual((c.CURRENT/"background").resolve().name,"original.png")
        self.restored()

    def test_interrupted_before_layout(self):
        c=self.c
        self.interrupt_write("enable",c.LIVE)
        self.recover_interruption()
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n")

    def test_interrupted_native_layout(self):
        c=self.c
        def stop_in_layout(*args,**kwargs):
            if args[:5]==("omarchy","hyprland","workspace","layout","default"):
                self.fake(*args,**kwargs)
                raise SystemExit
            return self.fake(*args,**kwargs)
        with patch.object(c,"run",stop_in_layout), self.assertRaises(SystemExit):
            c.main("enable",{})
        self.assertEqual(c.saved_modes(),{"default.lua":"dwindle"})
        self.recover_interruption()

    def test_interrupted_workspace_publication(self):
        c=self.c
        for name in ("2.lua","4.lua","6.lua","default.lua"):
            with self.subTest(name=name):
                self.fail_reload=False
                c.SHELL.write_bytes(c.encode(self.orig))
                self.interrupt_write("enable",c.LAYOUT/name)
                plan=json.loads(c.LIVE.read_bytes())["floating"]
                self.assertEqual(set(plan),{"default.lua","2.lua","4.lua","6.lua"})
                self.assertEqual(c.saved_modes()[name],plan[name])
                self.recover_interruption()

    def test_interrupted_layout_recovery_keeps_later_edits(self):
        c=self.c
        self.interrupt_write("enable",c.LAYOUT/"default.lua")
        (c.LAYOUT/"4.lua").write_text("-- personal")
        (c.LAYOUT/"9.lua").write_text("-- new")
        self.interrupt_write("recover",c.LAYOUT/"default.lua")
        self.assertTrue(c.main("recover",{})["restored"])
        self.assertEqual(c.saved_modes(),{"default.lua":"dwindle","4.lua":"-- personal","9.lua":"-- new"})

    def test_layout_without_previous_default(self):
        c=self.c
        (c.LAYOUT/"default.lua").unlink()
        self.interrupt_write("enable",c.LAYOUT/"default.lua")
        self.assertTrue(c.main("recover",{})["restored"])
        self.assertEqual(c.saved_modes(),{})

    def test_legacy_untracked_overrides_need_review(self):
        c=self.c
        self.interrupt_write("enable",c.LIVE)
        legacy=json.loads(c.LIVE.read_bytes())
        del legacy["floating"]
        c.LIVE.write_bytes(c.encode(legacy))
        (c.LAYOUT/"4.lua").write_text("-- unknown")
        (c.LAYOUT/"default.lua").write_text(c.FLOATING_DEFAULT)
        with self.assertRaisesRegex(ValueError,"numbered workspace"):
            c.main("recover",{})
        self.assertIn("activation",json.loads(c.LIVE.read_bytes()))
        self.assertEqual((c.LAYOUT/"4.lua").read_text(),"-- unknown")
        (c.LAYOUT/"4.lua").rename(c.HOME/"keep.lua")
        self.recover_interruption()

    def test_late_layout_during_planning(self):
        c=self.c
        def late(*cmd,**env):
            output=self.fake(*cmd,**env)
            if "XDG_STATE_HOME" in env:
                (c.LAYOUT/"2.lua").write_text("-- saved elsewhere")
            return output
        with patch.object(c,"run",late), self.assertRaisesRegex(ValueError,"changed during setup"):
            c.main("enable",{})
        self.assertTrue(c.main("recover",{})["restored"])
        self.assertEqual(c.saved_modes(),{"default.lua":"dwindle","2.lua":"-- saved elsewhere"})

    def test_retry_normal_layout_restore(self):
        c=self.c
        c.main("enable",{})
        self.interrupt_write("restore",c.LAYOUT/"default.lua")
        self.assertIn("restoreLayouts",json.loads(c.LIVE.read_bytes()))
        self.recover_interruption()

    def test_recovery_requires_original_layout_root(self):
        c=self.c
        self.interrupt_write("enable",c.LAYOUT/"default.lua")
        with patch.object(c,"LAYOUT",c.HOME/"other"), self.assertRaisesRegex(ValueError,"XDG_STATE_HOME"):
            c.main("recover",{})
        self.assertIn("activation",json.loads(c.LIVE.read_bytes()))
        self.recover_interruption()

    def test_conflicting_workspace_files_are_preserved(self):
        c=self.c
        existing=c.LAYOUT/"2.lua"
        existing.write_bytes(b"-- personal\r\n")
        c.main("enable",{})
        self.assertNotIn("floating",json.loads(c.LIVE.read_bytes()))
        c.main("recover",{})
        self.assertEqual(existing.read_bytes(),b"-- personal\r\n")
        self.assertEqual((c.LAYOUT/"default.lua").read_text(),"dwindle")

    def test_verify_restore_before_success(self):
        c=self.c
        self.interrupt_write("enable",c.LAYOUT/"default.lua")
        override=c.LAYOUT/"2.lua"
        unlink=Path.unlink
        def skip(path,*args,**kwargs):
            if path!=override:
                unlink(path,*args,**kwargs)
        with patch.object(Path,"unlink",skip),self.assertRaisesRegex(ValueError,"during recovery"):
            c.main("recover",{})
        self.assertTrue(override.exists())
        self.recover_interruption()

    def test_interrupted_theme_and_later_wallpaper(self):
        c=self.c
        def stop_after_theme(*args,**kwargs):
            result=self.fake(*args,**kwargs)
            if args[:3]==("omarchy","theme","set"):
                raise SystemExit
            return result
        with patch.object(c,"run",stop_after_theme), self.assertRaises(SystemExit):
            c.main("activate",{"keepLayout":True})
        newer=c.CURRENT/"new.png"
        newer.write_bytes(b"later wallpaper")
        (c.CURRENT/"background").unlink()
        (c.CURRENT/"background").symlink_to(newer)
        c.main("recover",{})
        self.assertEqual((c.CURRENT/"background").resolve(),newer)
        self.assertEqual((c.CURRENT/"theme.name").read_text(),"existing")

    def test_interrupted_after_hyprland(self):
        c=self.c
        self.interrupt_write("enable",c.HYPR)
        self.assertIn(b"-- BEGIN vahid.cove",c.HYPR.read_bytes())
        c.HYPR.write_bytes(c.HYPR.read_bytes()+b"-- later change\n")
        self.recover_interruption()
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n-- later change\n")
        self.assertFalse(c.PREFS.exists())

    def test_interrupted_after_preferences(self):
        c=self.c
        c.SAVE.mkdir(parents=True,exist_ok=True)
        prior=b'{"custom":"keep this"}\n'
        c.PREFS.write_bytes(prior)
        self.interrupt_write("enable",c.PREFS)
        self.assertNotEqual(c.PREFS.read_bytes(),prior)
        self.recover_interruption()
        self.assertEqual(c.PREFS.read_bytes(),prior)

    def test_interrupted_after_shell_and_during_recovery(self):
        c=self.c
        self.interrupt_write("enable",c.SHELL)
        data=json.loads(c.SHELL.read_bytes())
        data["dock"]["pinned"].append("user-pin")
        data["other"]={"custom":True}
        c.SHELL.write_bytes(c.encode(data))
        c.PREFS.write_bytes(b'{"newer":true}')
        self.interrupt_write("recover",c.SHELL)
        self.recover_interruption()
        recovered=json.loads(c.SHELL.read_bytes())
        self.assertEqual(recovered["dock"]["pinned"],["example","user-pin"])
        self.assertEqual(recovered["other"],data["other"])
        self.assertEqual(c.PREFS.read_bytes(),b'{"newer":true}')
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n")

    def test_interrupted_setup_keeps_modified_block(self):
        c=self.c
        self.interrupt_write("enable",c.SHELL)
        valid=c.HYPR.read_bytes()
        edited=valid.replace(b"-- BEGIN vahid.cove",b"-- BEGIN vahid.cove\n-- edited")
        c.HYPR.write_bytes(edited)
        with self.assertRaisesRegex(ValueError,"changed externally"):
            c.main("recover",{})
        self.assertEqual(c.HYPR.read_bytes(),edited)
        c.HYPR.write_bytes(valid)
        self.recover_interruption()
        self.assertFalse(c.PREFS.exists())

    def test_upgrade_prints_only_when_owned(self):
        import hashlib
        c=self.c
        c.main("enable",{})
        c.main("apply",{"dockTrash":False,"dockSize":.58})
        dest=c.CONFIG/"themes"/c.THEMES[1]/"backgrounds"
        for digest in c.LEGACY_PRINTS.values():
            self.assertRegex(digest,"^[a-f0-9]{64}$")
        source=dest/"arc-dark.png"
        custom=dest/"lake.png"
        old=b"previous bundled art"
        source.write_bytes(old)
        custom.write_bytes(b"edited")
        original=json.loads(c.PREFS.read_bytes())
        c.PREFS.write_bytes(c.encode({**original, "wallColor":"#000000"}))
        with patch.dict(c.LEGACY_PRINTS,{"arc-dark.png":hashlib.sha256(old).hexdigest()}):
            c.main("upgrade",{})
            self.assertEqual(source.read_bytes(),(c.ROOT/"assets/arc-dark.png").read_bytes())
            self.assertEqual(custom.read_bytes(),b"edited")
        prefs=json.loads(c.PREFS.read_bytes())
        self.assertEqual(prefs["wallColor"],original["wallColor"])
        self.assertFalse(prefs["dockTrash"])
        self.assertEqual(prefs["dockSize"],.58)
        c.main("restore",{})
        self.restored()

    def test_support_no_untrusted_content(self):
        c=self.c
        private="sensitive-owner@host /secret/path"
        with patch.object(c,"doctor",side_effect=ValueError(private)), patch.object(c,"run",return_value=private):
            output=c.main("support",{})["report"]
            self.assertNotIn("sensitive",output)
            self.assertNotIn("path",output)
            self.assertIn("needs review",output)
        with patch.object(c,"doctor",return_value={"ok":True,"fontCache":{"status":private}}):
            self.assertNotIn(private,c.main("support",{})["report"])
        self.assertIn("shell.json",c.recovery_hint("Bar layout changed outside Cove"))
        self.assertIn("hyprland.lua",c.recovery_hint("Custom Alt+Tab detected"))
        self.assertFalse(c.DEFAULTS["noticeBodies"])
        self.assertFalse(c.DEFAULTS["noticeHistory"])

    def test_roundtrip(self):
        c = self.c
        c.main("enable",{})
        shell = json.loads(c.SHELL.read_bytes())
        self.assertEqual(shell["dock"]["pinned"],[c.MENU,"example"])
        self.assertIn({"id":"extra","setting":123},shell["bar"]["layout"]["right"])
        self.assertEqual(shell["bar"]["layout"]["left"],[
            {"id":"omarchy.menu"},{"id":c.PLUGIN,"control":"workspaces"},{"id":c.PLUGIN}])
        status = shell["bar"]["layout"]["right"][-1]
        self.assertEqual(status["control"],"settings")
        self.assertTrue(all(status[k] for k in ("inlineTray","clock","compactStatus","battery","wifi","dateVisible")))
        self.assertFalse(any(status[k] for k in ("seconds","time24","percentage")))
        self.assertIn("omarchy.dock", shell["disabledPlugins"])
        self.assertEqual(c.DEFAULTS["border"], 2)
        self.assertNotIn("widgets", c.DEFAULTS)
        self.assertEqual(c.layouts(), {"windowLayout":0, "defaultLayout":1})
        c.main("apply",{"windowLayout":1,"defaultLayout":0})
        self.assertEqual(c.layouts(), {"windowLayout":1, "defaultLayout":0})
        shell["idle"]["lock"] = 120
        c.SHELL.write_bytes(c.encode(shell))
        c.HYPR.write_bytes(b"-- outside edit\n"+c.HYPR.read_bytes())
        change = {"natural":True,"tap":False,"tracking":-.35,"appearance":0,"wallpaper":2,
                  "rounding":9,"blur":False,"repeatRate":36,"outerGap":8,"dockPosition":2,"dockSize":.65,"indicators":False,"magnification":.2,"seconds":True,"barBackground":True}
        c.main("apply",change)
        c.main("apply",change)
        self.assertEqual(self.wall.name,"coast.png")
        self.assertEqual(c.HYPR.read_bytes().count(b"-- BEGIN"),1)
        c.main("restore",{})
        self.orig["idle"]["lock"] = 120
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)
        self.assertEqual(c.HYPR.read_bytes(),b"-- outside edit\n-- user config\n")
        self.restored()
        c.main("enable",{})
        c.main("restore",{})
        self.restored()

    def test_flat_status_row(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        original["centerBegin"]=[{"id":"omarchy.indicators","items":["StayAwake"],"alwaysShow":False}]
        original["centerEnd"]=[{"id":"weather","units":"celsius"}]
        original["tray"]=[{"id":"custom","value":"one"},{"id":"custom","value":"two"}]
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        c.main("apply",{"seconds":True,"bluetooth":True})
        layout=json.loads(c.SHELL.read_bytes())["bar"]["layout"]
        for section in ("tray","centerBegin","center","centerEnd"):
            self.assertEqual(layout[section],[])
        self.assertEqual(layout["right"][:5],[
            {"id":"omarchy.indicators","items":["StayAwake"],"alwaysShow":True},
            *original["centerEnd"], *original["tray"], original["right"][0]])
        self.assertFalse(any(row["id"]=="omarchy.tray" for row in layout["right"]))
        self.assertTrue(layout["right"][-1]["inlineTray"])
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_status_roundtrip(self):
        c=self.c
        native=[{"id":"omarchy.agents"},{"id":"omarchy.indicators","items":["StayAwake"]}]
        marks=[{"id":"omarchy.weather","units":"celsius"},{"id":"harshith.system-monitor","barMode":"Adaptive"},
               {"id":"omarchy.keyboard-layout"}]
        self.orig["bar"]["layout"]["right"].extend(native+marks)
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        shell=json.loads(c.SHELL.read_bytes())
        bar=shell["bar"]
        self.assertEqual(bar["layout"]["right"][-1]["statusItems"],marks)
        bar["layout"]=c.unpack_status(bar["layout"])
        c.SHELL.write_bytes(c.encode(shell))
        c.main("upgrade",{})
        packed=json.loads(c.SHELL.read_bytes())["bar"]["layout"]
        self.assertEqual(packed["right"][-1]["statusItems"],marks)
        self.assertIn(native[0],packed["right"])
        c.main("customize",{"nativeMonitor":True})
        self.assertIn(marks[1],json.loads(c.SHELL.read_bytes())["bar"]["layout"]["right"])
        c.main("customize",{"nativeMonitor":False})
        c.main("customize",{"menuOrder":["w:omarchy.weather:1","w:omarchy.keyboard-layout:1","c:controls"],
                            "menuModes":{"w:omarchy.weather:1":"drawer"}})
        self.assertEqual(json.loads(c.SHELL.read_bytes())["bar"]["layout"]["tray"][0]["statusItems"],marks[:1])
        c.main("apply",{"compactStatus":False})
        self.assertIn(marks[0],json.loads(c.SHELL.read_bytes())["bar"]["layout"]["tray"])
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_workspace_widget_upgrade(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        original["left"][-1]["extraOption"]=True
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        shell=json.loads(c.SHELL.read_bytes())
        shell["bar"]["layout"]=c.layout(original,c.DEFAULTS,legacy_strip=True)
        shell["bar"]["layout"]["right"].reverse()
        shell["bar"]["background"]="glassy"
        c.SHELL.write_bytes(c.encode(shell))
        c.main("upgrade",{})
        shell["bar"]["layout"]["left"][1]={
            "id":c.PLUGIN,"control":"workspaces","workspaceSettings":{"extraOption":True}}
        self.assertEqual(json.loads(c.SHELL.read_bytes()),shell)
        c.main("upgrade",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),shell)
        c.main("apply",{"barStyle":0})
        self.assertEqual(c.main("status",{})["barStyle"],0)
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_flat_custom_order(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        custom={"right":[{"id":"omarchy.tray"},{"id":"omarchy.indicators"},{"id":"user.audio"}],
                "tray":[{"id":"custom"},{"id":"omarchy.clock"},{"id":"omarchy.bluetooth"}]}
        flat=c.layout(original,c.DEFAULTS,custom)
        self.assertEqual([x["id"] for x in flat["right"]],
                         ["custom","omarchy.indicators","user.audio",c.PLUGIN])
        self.assertEqual(flat["right"][1]["alwaysShow"],True)
        self.assertEqual(c.layout(original,c.DEFAULTS,flat),flat)
        self.assertNotIn("alwaysShow",custom["right"][1])

    def test_control_center_indicators(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        reminder={"id":"Reminder","custom":7}
        original["centerBegin"]=[
            {"id":"omarchy.indicators"},
            {"id":"omarchy.indicators","items":["NightLight",reminder,{"id":"Dnd"}]},
            {"id":"omarchy.indicators","indicators":[{"id":"NightLight"},"Dnd"]},
            {"id":"omarchy.indicators","items":["NightLight"]}]
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        c.main("apply",{"seconds":True})
        rows=json.loads(c.SHELL.read_bytes())["bar"]["layout"]["right"]
        indicators=[w for w in rows if w["id"]=="omarchy.indicators"]
        self.assertEqual([w["items"] for w in indicators],
                         [["PasswordlessSudo","PasswordlessLogin","RemoteSession","StayAwake"]])
        self.assertNotIn("Dnd",json.dumps(indicators))
        self.assertNotIn("NightLight",json.dumps(indicators))
        self.assertTrue(all(w["alwaysShow"] for w in indicators))
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_dnd_migration(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        original["right"].append({"id":"omarchy.indicators","items":["Dnd","Reminder"]})
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        legacy=json.loads(c.SHELL.read_bytes())
        legacy["bar"]["layout"]=c.layout(original,c.DEFAULTS,legacy_dnd=True)
        self.assertIn("Dnd",json.dumps(legacy))
        c.SHELL.write_bytes(c.encode(legacy))
        c.main("apply",{})
        self.assertNotIn("Dnd",c.SHELL.read_text())
        self.assertNotIn("Reminder",c.SHELL.read_text())
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_move_native_actions_from_080(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        original["right"].append({"id":"omarchy.indicators"})
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        data=json.loads(c.SHELL.read_bytes())
        data["bar"]["layout"]=c.layout(original,c.DEFAULTS,legacy_controls=True,legacy_strip=True)
        row=data["bar"]["layout"]["right"]
        row.insert(0,row.pop(next(i for i,v in enumerate(row) if v["id"]=="omarchy.indicators")))
        c.SHELL.write_bytes(c.encode(data))
        for _ in range(2):
            c.main("upgrade",{})
            row=json.loads(c.SHELL.read_bytes())["bar"]["layout"]["right"]
            self.assertEqual(row[0]["items"],["PasswordlessSudo","PasswordlessLogin","RemoteSession","StayAwake"])
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_gesture_dispatch(self):
        c=self.c
        lua=b"""
local swipe,command
local function ignore() end
o = {bind=ignore,rebind=ignore}
hl = {config=ignore,window_rule=ignore,layer_rule=ignore,dsp={global=ignore},
      gesture=function(spec) assert(not swipe); swipe=spec end,
      exec_cmd=function(cmd) command=cmd end}
""" + c.block(dict(c.DEFAULTS, overviewGesture=True)) + b"""
assert(swipe.fingers==4 and swipe.direction=="up" and not command)
swipe.action()
assert(command=="omarchy-shell coveDesktop overview")
"""
        subprocess.run(["lua","-"],input=lua,check=True)

    def test_mixed_menu(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        original["right"].extend([{"id":"other","opt":1},{"id":"extra","setting":456},{"id":"retired"}])
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        def layout(): return json.loads(c.SHELL.read_bytes())["bar"]["layout"]
        data=json.loads(c.SHELL.read_bytes())
        data["bar"]["layout"]["right"].remove({"id":"retired"})
        c.SHELL.write_bytes(c.encode(data))
        self.assertEqual(c.main("status",{})["menuWidgets"],["w:extra:1","w:other:1","w:extra:2"])
        order=["t:Steam","w:extra:2","c:controls","c:clock","t:Orca","w:extra:1","w:other:1"]
        modes={"w:other:1":"drawer","w:extra:1":"hidden","t:Steam":"pinned"}
        c.main("customize",{"menuOrder":order,"menuModes":modes})
        head,*rows=layout()["right"]
        self.assertEqual(head["control"],"drawer")
        self.assertTrue(head["drawerWidgets"])
        self.assertEqual(rows[0]["control"],"icons")
        self.assertEqual(rows[0]["iconKeys"],["t:Steam"])
        self.assertEqual(rows[1],{"id":"extra","setting":456})
        self.assertEqual(rows[2]["control"],"settings")
        self.assertIn("t:Orca",rows[2]["iconKeys"])
        self.assertEqual(layout()["tray"],[{"id":"other","opt":1}])
        self.assertNotIn("retired",str(layout()))
        c.main("apply",{"seconds":True})
        self.assertTrue(layout()["right"][3]["seconds"])
        c.main("customize",{"menuModes":{}})
        self.assertIn({"id":"extra","setting":123},layout()["right"])
        self.assertEqual(layout()["tray"],[])
        c.main("restore",{})
        original["right"].remove({"id":"retired"})
        self.assertEqual(layout(),original)

    def test_leading_drawer_migration(self):
        c=self.c
        c.main("enable",{})
        order=["w:extra:1","t:Orca","t:steam","c:wifi","c:controls","c:clock"]
        modes={"t:Orca":"drawer","t:steam":"drawer"}
        c.main("customize",{"menuOrder":order,"menuModes":modes})
        active=json.loads(c.LIVE.read_bytes())
        prefs=c.PREFS.read_bytes()
        data=json.loads(c.SHELL.read_bytes())
        data["bar"]["layout"]=c.fields(active["applied"],active["original"],legacy_drawer=True)["bar"]["layout"]
        self.assertEqual(data["bar"]["layout"]["right"][0]["id"],"extra")
        c.SHELL.write_bytes(c.encode(data))
        def layout(): return json.loads(c.SHELL.read_bytes())["bar"]["layout"]
        for _ in range(2):
            c.main("upgrade",{})
            head,widget,group=layout()["right"]
            self.assertEqual(head["control"],"drawer")
            self.assertEqual(head["iconKeys"],["t:Orca","t:steam"])
            self.assertEqual(widget,{"id":"extra","setting":123})
            self.assertEqual(group["control"],"settings")
            self.assertTrue(group["leadingDrawer"])
            self.assertNotIn("t:steam",group["iconKeys"])
            self.assertEqual(c.PREFS.read_bytes(),prefs)
        modes["w:extra:1"]="drawer"
        order[0],order[1]=order[1],order[0]
        c.main("customize",{"menuOrder":order,"menuModes":modes})
        overflow,widget=layout()["tray"]
        self.assertEqual(overflow["iconKeys"],["t:Orca"])
        self.assertEqual(widget,{"id":"extra","setting":123})
        self.assertEqual(layout()["right"][0]["iconKeys"],["t:steam"])
        c.main("customize",{"menuModes":{}})
        self.assertFalse(any(row.get("control")=="drawer" for row in layout()["right"]))
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_native_moves_across_drawer(self):
        c=self.c
        original=self.orig["bar"]["layout"]
        original["right"].extend([{"id":"second"},{"id":"keyboard"},{"id":"weather"}])
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        c.main("customize",{"menuOrder":["w:extra:1","w:second:1","w:weather:1","w:keyboard:1","t:App","c:controls","c:clock"],
                            "menuModes":{"w:keyboard:1":"drawer","w:weather:1":"drawer","t:App":"drawer"}})
        data=json.loads(c.SHELL.read_bytes())
        layout=data["bar"]["layout"]
        rows=layout["right"]
        rows[1],rows[2]=rows[2],rows[1]
        rows.insert(-1,layout["tray"].pop())
        c.SHELL.write_bytes(c.encode(data))
        state=c.main("status",{})["studio"]
        self.assertEqual(state["menuModes"]["w:keyboard:1"],"pinned")
        self.assertEqual(state["menuOrder"][:2],["w:second:1","w:extra:1"])
        for _ in range(2):
            c.main("upgrade",{})
            self.assertEqual(json.loads(c.SHELL.read_bytes()),data)
            self.assertEqual(json.loads(c.PREFS.read_bytes())["studio"],state)
        rows[2]["setting"]=987
        c.SHELL.write_bytes(c.encode(data))
        with self.assertRaises(ValueError): c.main("upgrade",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),data)
        rows[2]["setting"]=123
        c.SHELL.write_bytes(c.encode(data))
        c.main("apply",{"seconds":True})
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_removed_widget_stays_removed(self):
        c=self.c
        c.main("enable",{})
        now=json.loads(c.SHELL.read_bytes())
        now["bar"]["layout"]["right"].remove({"id":"extra","setting":123})
        c.SHELL.write_bytes(c.encode(now))
        c.main("apply",{"seconds":True})
        self.assertNotIn('"extra"',c.SHELL.read_text())
        c.main("restore",{})
        self.assertNotIn('"extra"',c.SHELL.read_text())

    def test_menu_rejects_malformed_keys(self):
        for bad in [{"menuOrder":["t:foo","t:foo"]},{"menuModes":{"c:controls":"hidden"}},
                    {"menuModes":{"w:extra:1":"enable"}},{"menuOrder":["t:line\nbreak"]},
                    {"menuOrder":["t:"+"x"*201]},{"menuOrder":["w:plugin:0"]}]:
            with self.assertRaises(ValueError): self.c.studio.validate(bad)

    def test_glass_rule_upgrade(self):
        c=self.c
        c.main("enable",{})
        old=c.HYPR.read_text().replace(c.ALT_HOLD.decode(),"").replace(c.GLASS_RULE,"")
        c.HYPR.write_text(old)
        self.assertTrue(c.main("doctor",{})["ok"])
        c.main("upgrade",{})
        self.assertEqual(c.HYPR.read_text().count(c.GLASS_RULE),1)
        c.main("restore",{})
        self.assertEqual(c.HYPR.read_text(),"-- user config\n")

    def test_bar_styles(self):
        c=self.c
        self.orig["bar"]["background"]="opaque"
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        self.assertAlmostEqual(c.DEFAULTS["magnification"],.62)
        for value,style in [(1,"glassy"),(2,"opaque"),(0,"none")]:
            c.main("apply",{"barStyle":value})
            shell=json.loads(c.SHELL.read_bytes())
            self.assertEqual(shell["bar"]["background"],style)
            self.assertEqual(c.bar_style(shell),value)
        shell["bar"]["background"]="opaque"
        c.SHELL.write_bytes(c.encode(shell))
        c.main("apply",{"barStyle":0,"magnification":0})
        self.assertEqual(c.bar_style(json.loads(c.SHELL.read_bytes())),0)
        self.assertEqual(json.loads(c.PREFS.read_bytes())["magnification"],0)
        with self.assertRaises(ValueError): c.main("apply",{"barStyle":3})
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_reviewed_apply_detects_conflict_and_merges_unrelated_changes(self):
        c=self.c
        c.main("enable",{})
        c.main("customize",{"favorites":[20]})
        c.main("apply-reviewed",{"observed":{"studio":{}},"changes":{"studio":{"agenda":True}}})
        self.assertEqual(c.main("status",{})["studio"]["favorites"],[20])
        with self.assertRaisesRegex(ValueError,"another window"):
            c.main("apply-reviewed",{"observed":{"studio":{}},"changes":{"studio":{"favorites":[30]}}})
        before=c.main("status",{})["dockSize"]
        c.main("apply",{"dockSize":.8})
        with self.assertRaisesRegex(ValueError,"another window"):
            c.main("apply-reviewed",{"observed":{"dockSize":before},"changes":{"dockSize":.3}})
        self.assertEqual(c.main("status",{})["dockSize"],.8)
        c.main("restore",{})

    def test_idle_and_frames(self):
        c=self.c
        original=b'-- config\nrequire("default.hypr.toggles")\n'
        c.HYPR.write_bytes(original)
        self.orig["idle"]["screensaver"]=110
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        self.assertIn(b"-- Cove window controls",c.HYPR.read_bytes())
        c.main("apply",{"lockAfter":600,"saverAfter":120,"noticeBodies":False})
        self.assertEqual(json.loads(c.SHELL.read_bytes())["idle"],{"lock":600,"screensaver":120})
        c.main("restore",{})
        self.assertEqual(c.HYPR.read_bytes(),original)
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_cached_posters_skip_rescan_but_new_videos_require_membership(self):
        path=self.c.HOME/"movie.mp4"
        path.touch()
        with patch.object(data,"HOME",self.c.HOME), patch.object(data,"catalog",return_value=[]) as catalog:
            target=data.poster_path(path,path.stat())
            target.parent.mkdir(parents=True)
            target.touch()
            data.posters([str(path)])
            catalog.assert_not_called()
            os.utime(path,ns=(1,1))
            data.posters([str(path)])
            catalog.assert_called_once()
            self.assertFalse(any(call.args[0]=="ffmpegthumbnailer" for call in data.read.call_args_list))

    def test_library(self):
        c=self.c
        f=c.CONFIG/"backgrounds/test/loops/demo.mp4"
        f.parent.mkdir(parents=True)
        f.write_bytes(b"movie")
        c.main("enable",{})
        prism=next(r for r in data.catalog(None,True) if r["name"]=="prism")
        self.assertTrue(prism["uhd"])
        california=[r for r in data.catalog(None,True) if r["group"]=="California"]
        self.assertEqual(len(california),2)
        self.assertTrue(all(r["uhd"] for r in california))
        c.main("apply",{"wallpaper":california[0]["path"]})
        self.assertEqual(self.wall.name,"Point-Reyes.jpg")
        c.main("apply",{"wallpaper":prism["path"]})
        self.assertEqual(self.wall.name,"prism.png")
        c.main("apply",{"wallpaper":str(f)})
        self.assertEqual(self.wall,f)
        self.assertTrue(any(r["active"] and r["video"] for r in data.catalog(f)))
        with self.assertRaises(ValueError):
            c.main("apply",{"wallpaper":"/etc/passwd"})
        c.main("restore",{})
        self.restored()

    def test_arc(self):
        c = self.c
        c.main("enable",{})
        self.assertEqual(self.wall.name,"arc-dark.png")
        self.assertEqual([row["preset"] for row in data.catalog(self.wall) if row["active"]],[4])
        self.assertEqual(c.main("status",{})["wallpaper"],5)
        c.main("apply",{"appearance":0})
        self.assertEqual(self.wall.name,"arc-light.png")
        c.main("apply",{"wallpaper":3})
        c.main("apply",{"appearance":1})
        self.assertEqual(self.wall.name,"arc-light.png")
        c.main("apply",{"wallpaper":5})
        self.assertEqual(self.wall.name,"arc-dark.png")
        other = c.CURRENT/"original.png"
        self.fake("omarchy","theme","bg","set",str(other))
        self.assertEqual(c.main("status",{})["wallpaper"],str(other))
        c.main("apply",{"appearance":0})
        self.assertEqual(self.wall,other)
        c.main("apply",{"wallpaper":5})
        self.assertEqual(self.wall.name,"arc-light.png")
        c.main("restore",{})
        self.restored()

    def test_status_options(self):
        c = self.c
        original = self.orig["bar"]["layout"]
        power = {"id":"omarchy.power","showPercentage":True}
        original["right"].append(power)
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        def right():
            return json.loads(c.SHELL.read_bytes())["bar"]["layout"]["right"]
        options = dict(percentage=True, settingsIcon=False, time24=True, dateVisible=False)
        c.main("apply",options)
        self.assertNotIn(power,right())
        self.assertEqual({k:right()[-1][k] for k in options},options)
        c.main("apply",{"compactStatus":False})
        self.assertIn(power,right())
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)
        legacy = c.layout(original,{"clock":True,"seconds":False})
        self.assertEqual(legacy["right"][-1],{"id":c.PLUGIN,"control":"settings","inlineTray":True,"clock":True,"seconds":False})

    def test_upgrade_power_shortcut(self):
        c = self.c
        legacy = {k:v for k,v in c.DEFAULTS.items() if k not in (
            "compactStatus","battery","percentage","settingsIcon","dateVisible","time24")}
        with patch.object(c,"DEFAULTS",dict(legacy,wifi=False,wallpaper=0)):
            c.main("enable",{})
        binds = [dict(modmask=68,key="P",description="Power",dispatcher="HL.Dispatcher(global)"),
                 dict(modmask=8,key="Tab",description="Cove next app")]
        c.run=lambda *args,**kw: json.dumps(binds) if args[-1]=="binds" else self.fake(*args,**kw)
        c.main("apply",{"compactStatus":True,"wifi":True,"wallpaper":5})
        self.assertIn("coveSettings show battery",c.HYPR.read_text())
        self.assertEqual(self.wall.name,"arc-dark.png")
        c.main("restore",{})
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n")
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)
        self.restored()

    def test_partial_failure(self):
        c = self.c
        self.fail_reload = True
        with self.assertRaises(RuntimeError):
            c.main("enable",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n")
        self.restored()

    def test_switcher_upgrade(self):
        c=self.c
        c.main("enable",{})
        current=c.HYPR.read_bytes()
        self.assertEqual(current.count(c.ALT_HOLD),1)
        previous=current.replace(c.ALT_HOLD,b"")
        c.HYPR.write_bytes(previous.replace(b"Select Cove app",b"Custom switch"))
        with self.assertRaisesRegex(ValueError,"changed externally"):
            c.main("upgrade",{})
        c.HYPR.write_bytes(previous)
        c.main("upgrade",{})
        self.assertEqual(c.HYPR.read_bytes(),current)
        c.main("restore",{})
        self.assertEqual(c.HYPR.read_bytes(),b"-- user config\n")

    def test_existing_install(self):
        c=self.c
        c.main("enable",{})
        record=json.loads(c.LIVE.read_bytes())
        record["shortcuts"]["search"]=True
        record["applied"]["searchIcon"]=True
        c.LIVE.write_bytes(c.encode(record))
        lua=c.HYPR.read_text().replace(c.ALT_HOLD.decode(),"").replace("dock|apps|switcher|overview","dock|apps|search|switcher")
        lua=lua.replace("end\nif hl.plugin", 'end\no.bind("ALT + SPACE", "Search apps and windows", hl.dsp.global("cove:search"))\nif hl.plugin')
        c.HYPR.write_text(lua)
        for theme in c.THEMES:
            path=c.CONFIG/"themes"/theme/"shell.toml"
            path.write_bytes(path.read_bytes().split(b"\n[menu]")[0])
        data=json.loads(c.SHELL.read_bytes())
        data["bar"]["background"]="glassy"
        right=data["bar"]["layout"]["right"]
        right[-1]["searchIcon"]=True
        right.reverse()
        c.SHELL.write_bytes(c.encode(data))
        self.fail_reload=True
        with self.assertRaises(RuntimeError): c.main("upgrade",{})
        self.assertEqual(c.HYPR.read_text(),lua)
        self.assertEqual(json.loads(c.SHELL.read_bytes()),data)
        self.assertNotIn("[menu]",path.read_text())
        c.main("upgrade",{})
        c.main("apply",{"seconds":True})
        self.assertNotIn("searchIcon",c.SHELL.read_text())
        self.assertNotIn("cove:search",c.HYPR.read_text())
        self.assertNotIn("+ SPACE",c.HYPR.read_text())
        self.assertIn("[menu]",path.read_text())
        self.assertTrue(json.loads(c.SHELL.read_bytes())["bar"]["layout"]["right"][0]["seconds"])
        c.main("restore",{})
        self.orig["bar"]["background"]="glassy"
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_exported_menu(self):
        import appmenu
        props={"label":"_Show __Guides","toggle-state":1,"shortcut":[["Control","G"]]}
        row,=appmenu.children((0,{},[(12,props,[]),(13,{"visible":False,"label":"hidden"},[])]))
        self.assertEqual((row["label"],row["mark"],row["shortcut"]),("Show _Guides","✓ ","Ctrl+G"))
        self.assertTrue(appmenu.allowed(12,row["label"],[(12,props)]))
        for change in ({"enabled":False},{"label":"New"},{"visible":False},{"children-display":"submenu"}):
            self.assertFalse(appmenu.allowed(12,row["label"],[(12,props|change)]))
        self.assertFalse(appmenu.allowed(12,row["label"],[]))

    def test_trash_target(self):
        root = self.c.HOME / "User Data"
        with patch.dict(os.environ, XDG_DATA_HOME=str(root)), patch.object(data, "read") as default:
            default.side_effect = ["other.desktop", "", "another-manager.desktop"]
            self.assertEqual(data.trash_target(), "trash:///")
            self.assertEqual(data.trash_target(), "trash:///")
            self.assertFalse(root.exists())
            default.side_effect = ["", "folio.desktop", "folio.desktop"]
            files = root / "Trash/files"
            self.assertEqual(data.trash_target(), str(files))
            self.assertTrue(files.is_dir())
            (files / "example").touch()
            self.assertEqual(data.trash_target(), str(files))
            self.assertTrue((files / "example").exists())

    def test_independent_file_tiles_and_legacy_settings(self):
        c=self.c
        c.main("enable",{})
        # A previous installation hid both folders using a single flag.
        original=json.loads(c.LIVE.read_bytes())
        prefs=original["applied"]
        del prefs["dockDownloads"], prefs["dockTrash"]
        prefs["dockFiles"]=False
        c.LIVE.write_bytes(c.encode(original))
        before=c.SHELL.read_bytes()
        def shown():
            state=c.main("status",{})
            return state["dockDownloads"],state["dockTrash"]
        self.assertEqual(shown(),(False,False))
        c.main("apply",{"dockTrash":True})
        self.assertEqual(shown(),(False,True))
        c.main("profile-save",{"slot":"Work"})
        c.main("apply",{"dockFiles":True})
        c.main("apply",{"dockTrash":False})
        self.assertEqual(shown(),(True,False))
        self.assertFalse(json.loads(c.PREFS.read_bytes())["dockTrash"])
        self.assertEqual(c.SHELL.read_bytes(),before)
        row=c.main("status",{})["recent"][0]
        c.main("history-load",{"at":row["at"]})
        self.assertEqual(shown(),(True,True))
        c.main("profile-load",{"slot":"Work"})
        self.assertEqual(shown(),(False,True))
        old=c.HOME/"old.json"
        old.write_bytes(c.encode({"format":"vahid.cove/1","values":{"dockFiles":False}}))
        self.assertEqual(c.main("import",{"path":str(old)}),{"dockDownloads":False,"dockTrash":False})
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_profile_and_history(self):
        c=self.c
        c.main("enable",{})
        c.main("profile-save",{"slot":"Work"})
        current=json.loads(c.SHELL.read_bytes())
        current["dock"]["pinned"]=["example"]
        c.SHELL.write_bytes(c.encode(current))
        c.main("apply",{"dockScope":1,"dockSize":.9,"overviewGesture":True,"wifiActive":True})
        status=c.main("status",{})
        self.assertIn("Work",status["savedProfiles"])
        self.assertIn("dockScope",status["recent"][0]["keys"])
        self.assertIn("hl.gesture",c.HYPR.read_text())
        c.main("history-load",{"at":status["recent"][0]["at"]})
        self.assertEqual(c.main("status",{})["dockScope"],0)
        self.assertNotIn("hl.gesture",c.HYPR.read_text())
        c.main("apply",{"dockScope":1})
        c.main("profile-load",{"slot":"Work"})
        self.assertEqual(c.main("status",{})["dockScope"],0)
        self.assertEqual(json.loads(c.SHELL.read_bytes())["dock"]["pinned"],[c.MENU,"example"])
        with self.assertRaises(ValueError): c.main("profile-load",{"slot":"missing"})
        with self.assertRaises(ValueError): c.main("apply",{"dockScope":2})
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_conflict(self):
        c = self.c
        c.main("enable",{})
        current = json.loads(c.SHELL.read_bytes())
        current["bar"]["layout"]["right"].append({"id":"new"})
        c.SHELL.write_bytes(c.encode(current))
        with self.assertRaises(ValueError):
            c.main("apply",{"seconds":True, "rounding":6})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),current)
        self.assertEqual(self.options()["rounding"],15)

    def test_control_center_and_shortcuts(self):
        c=self.c
        entries=self.orig["bar"]["layout"]
        entries["tray"]=[{"id":"omarchy.bluetooth"},{"id":"omarchy.monitor"},
                         {"id":"omarchy.network","custom":7},{"id":"omarchy.audio"}]
        c.SHELL.write_bytes(c.encode(self.orig))
        stock=[dict(modmask=mask,key=key,description=title,dispatcher="HL.Dispatcher(global)")
               for mask,key,title in c.PANEL_KEYS.values()]
        stock.append(dict(modmask=8,key="SPACE",description="Dictation"))
        c.run=lambda *args,**kw: json.dumps(stock) if args[-1]=="binds" else self.fake(*args,**kw)
        c.main("enable",{})
        def visible():
            bar=json.loads(c.SHELL.read_bytes())["bar"]["layout"]
            return [item["id"] for group in bar.values() for item in group]
        for widget in entries["tray"]+[{"id":"omarchy.clock"}]:
            self.assertNotIn(widget["id"],visible())
        self.assertIn('coveSettings show wifi',c.HYPR.read_text())
        self.assertNotIn('ALT + SPACE',c.HYPR.read_text())
        c.main("apply",{"wifi":True,"bluetooth":True,"clock":False,"seconds":True})
        self.assertNotIn("omarchy.clock",visible())
        self.assertNotIn("omarchy.bluetooth",visible())
        self.assertIn('coveSettings show battery',c.HYPR.read_text())
        self.assertIn('coveSettings show wifi',c.HYPR.read_text())
        c.main("apply",{"compactStatus":False})
        self.assertNotIn('coveSettings show battery',c.HYPR.read_text())
        self.assertEqual(visible().count("omarchy.power"),1)
        self.assertEqual(visible().count("omarchy.bluetooth"),1)
        self.assertIn(entries["tray"][2],json.loads(c.SHELL.read_bytes())["bar"]["layout"]["right"])
        self.assertNotIn('coveSettings show wifi',c.HYPR.read_text())
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)
        stock.append(dict(modmask=8,key="Tab",description="Custom switcher"))
        with self.assertRaisesRegex(ValueError,"Custom Alt"):
            c.main("enable",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_empty_dock_and_user_icons(self):
        c=self.c
        self.orig["dock"]={}
        self.orig["disabledPlugins"]=["omarchy.dock","user.example"]
        c.SHELL.write_bytes(c.encode(self.orig))
        c.main("enable",{})
        self.assertEqual(self.icons,"original")
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_portable_artwork(self):
        c=self.c
        spec=importlib.util.spec_from_file_location("tiles",c.ROOT/"build_tiles.py")
        tiles=importlib.util.module_from_spec(spec)
        spec.loader.exec_module(tiles)
        user=c.HOME/"my data"
        system=c.HOME/"apps"
        for root,app,extra in [(user,"hidden","Hidden=true"),(system,"hidden",""),
                               (user,"one",""),(system,"flatpak/org.example.Two","")]:
            f=root/"applications"/(app+".desktop")
            f.parent.mkdir(parents=True,exist_ok=True)
            pic=root/"logo.png"
            pic.write_bytes(b"fake")
            f.write_text(f"[Desktop Entry]\nType=Application\nIcon={pic}\nName=Sample\n{extra}\n")
        with patch.dict(os.environ,XDG_DATA_HOME=str(user),XDG_DATA_DIRS=str(system)),patch.object(tiles,"HOME",c.HOME):
            self.assertEqual(tiles.data_dirs()[:2],[user,system])
            with patch.object(tiles,"data_dirs",return_value=[user,system]),patch.object(tiles,"render",return_value="test"):
                tiles.build(None,c.HOME/"icons")
                data=json.loads((c.HOME/"icons.json").read_bytes())
                self.assertEqual(set(data["apps"]),{"one","flatpak-org.example.Two"})
                self.assertEqual(len(set(data["icons"].values())),2)
                with self.assertRaises(FileExistsError): tiles.build(None,c.HOME/"icons")

    def test_arc_upgrade_and_palette_ownership(self):
        c=self.c
        c.main("enable",{})
        mode=(c.CURRENT/"theme.name").read_text().strip()
        folder=c.CONFIG/"themes"/mode
        clip=folder/"backgrounds/intros/arc-dark.mp4"
        clip.unlink()
        undo=c.upgrade_palette(mode)
        self.assertEqual(clip.read_bytes(),(c.ROOT/"assets/intros/arc-dark.mp4").read_bytes())
        undo()
        self.assertFalse(clip.exists())
        clip.write_bytes(b"custom")
        c.upgrade_palette(mode)
        self.assertEqual(clip.read_bytes(),b"custom")
        target=c.CURRENT/"theme/shell.toml"
        target.parent.mkdir(exist_ok=True)
        target.write_bytes((folder/"shell.toml").read_bytes())
        self.assertTrue(c.lock_status().startswith("Cove "))
        (c.CONFIG/"shell.toml").write_text('[lock]\ntext = "#eeeeee"\n')
        self.assertEqual(c.lock_status(),"User overrides")
        (folder/"shell.toml").write_text("# custom")
        with self.assertRaisesRegex(ValueError,"Custom"):
            c.upgrade_palette(mode)

    def test_lock_palette(self):
        import tomllib
        for mode in self.c.THEMES:
            theme=tomllib.loads((self.c.ROOT/"themes"/mode/"shell.toml").read_text())
            self.assertEqual(set(theme),{"lock","menu","popups","tooltip"})
            lock=theme["lock"]
            self.assertGreaterEqual(lock["background-alpha"],.7)
            self.assertNotEqual(lock["text-error"],lock["text"])
            self.assertEqual(lock["border-width"],1)

    def test_customize_export_and_restore(self):
        c=self.c
        c.main("enable",{})
        c.main("customize",{"stage":True,"assign":{"folio":2},"corners":{"tr":"apps"}})
        c.main("customize",{"order":[3,1,2],"clockWidget":True})
        data=c.main("status",{})["studio"]
        self.assertEqual(data["assign"],{"folio":2})
        dest=c.HOME/"backup.json"
        c.main("export",{"path":str(dest)})
        self.assertEqual(dest.stat().st_mode & 0o777,0o600)
        self.assertEqual(c.main("import",{"path":str(dest)})["studio"],data)
        with self.assertRaises(ValueError): c.main("export",{"path":str(dest)})
        dest.write_text('{"format":"vahid.cove/1","values":{"studio":{"rules":{"a":"shell"}}}}')
        with self.assertRaises(ValueError): c.main("import",{"path":str(dest)})
        c.main("apply",{"dockScope":1,"dockSize":.8})
        row=c.main("status",{})["recent"][0]
        c.main("history-load",{"at":row["at"],"key":"dockScope"})
        self.assertEqual(c.main("status",{})["dockScope"],0)
        self.assertEqual(c.main("status",{})["dockSize"],.8)
        c.main("restore",{})
        self.assertEqual(json.loads(c.SHELL.read_bytes()),self.orig)

    def test_shortcut_safety(self):
        c=self.c
        c.main("enable",{})
        for studio in ({"shortcuts":{"apps":"SPACE"}},{"shortcuts":{"apps":"F1","desktop":"F1"}},
                       {"assign":{"x":-5}},{"corners":{"bl":"exec"}},{"dockGlass":101},{"names":{"1":"a\nb"}},
                       {"positions":{"D.calendar":[0,0,-1,1]}},{"icons":{"bad":"https://bad/x.png"}}):
            with self.assertRaises(ValueError): c.main("apply",{"studio":studio})
        desired={"studio":{"shortcuts":{"overview":"F6"}}}
        with self.assertRaises(ValueError):
            c.studio.conflicts({},desired,[{"modmask":65,"key":"F6","description":"Mine"}])
        c.main("apply",desired)
        self.assertIn("SUPER + SHIFT + F6",c.HYPR.read_text())
        self.assertNotIn("+ SPACE",c.HYPR.read_text())
        c.main("restore",{})
        self.assertNotIn("Cove Overview",c.HYPR.read_text())

    def test_desktop_sources(self):
        c=self.c
        group=c.CONFIG/"cove"/"calendars"
        group.mkdir(parents=True)
        (group/"demo.ics").write_text("BEGIN:VEVENT\nDTSTART:20990906T091500\nSUMMARY:Meeting\nEND:VEVENT")
        self.assertEqual(data.agenda()[0]["label"],"Meeting")
        folder=c.HOME/"Desktop"
        folder.mkdir()
        (folder/"Note 1.txt").write_text("ABC")
        (folder/".secret").write_text("123")
        (folder/"link").symlink_to(folder/"Note 1.txt")
        with patch.object(data,"HOME",c.HOME), patch.object(data,"read",return_value=""):
            result=data.desktop_files()
            self.assertEqual(len(result["files"]),1)
            self.assertIn("ABC",result["files"][0]["detail"])
        apps=c.HOME/"apps/applications"
        apps.mkdir(parents=True)
        launcher=apps/"test.desktop"
        launcher.write_text("[Desktop Entry]\nExec=test %U\n")
        urls=[(folder/"Note 1.txt").as_uri()]
        with patch.dict(os.environ,XDG_DATA_HOME=str(apps.parent)),patch.object(subprocess,"run") as call:
            call.return_value.returncode=0
            self.assertTrue(data.launch_files("test",urls))
            call.assert_called_once_with(["gio","launch",str(launcher),str(folder/"Note 1.txt")])
            self.assertFalse(data.launch_files("test",["https://example.org"]))
            launcher.write_text("[Desktop Entry]\nExec=test\n")
            self.assertFalse(data.launch_files("test",urls))

    def test_cache(self):
        c=self.c
        with patch.object(data,"HOME",c.HOME),patch.object(data,"image_info",return_value=True) as inspect:
            data.catalog(None,True)
            self.assertGreater(inspect.call_count,0)
            inspect.reset_mock()
            data.catalog(None,True)
            self.assertEqual(inspect.call_count,0)

    def test_font_check_through_activation_and_repair(self):
        c = self.c
        cache = c.FONT_CACHE
        self.assertEqual(cache, c.HOME / ".cache/fontconfig")
        cache.mkdir(parents=True)
        for fallback in c.font_health.SYSTEM.glob(c.font_health.PREFIX + "*"):
            if fallback.is_file() and not fallback.is_symlink():
                break
        else:
            self.skipTest("No native system font index")
        index = cache / fallback.name
        index.write_bytes(b"invalid Fontconfig data")
        self.assertEqual(c.main("font-check", {})["status"],"conflict")
        self.assertIn(["Font cache", "Conflicting user index", "conflict"], c.main("diagnostics", {}))
        self.assertFalse(c.SAVE.exists())
        self.assertEqual(c.main("enable", {})["fontCache"]["status"], "conflict")
        self.assertEqual(c.main("upgrade", {})["fontCache"]["status"], "conflict")
        self.assertTrue(index.exists())
        result = c.main("repair-fonts", {})
        self.assertEqual((Path(result["backup"]) / index.name).read_bytes(), b"invalid Fontconfig data")
        self.assertEqual(c.main("repair-fonts", {}), {"status":"clear"})

    def test_validation(self):
        c = self.c
        for changes in [{"rounding":-3},{"left":1},{"tap":"no"},{"wallpaper":9},
                        {"windowLayout":3},{"defaultLayout":-1},{"unknown":"a"},{"glass":float("nan")},{"scroll":1e5}]:
            with self.assertRaises(ValueError):
                c.validate(changes)
        c.HYPR.unlink()
        c.HYPR.symlink_to(c.SHELL)
        with self.assertRaises(ValueError):
            c.main("enable",{})


if __name__ == "__main__":
    unittest.main()

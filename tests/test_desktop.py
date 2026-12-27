"""Portable probes use staged data and never invoke the desktop."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import desktop_settings as d
import studio
import agent_settings


class TestDesktop(unittest.TestCase):
    def setUp(self):
        work=tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        home=Path(work.name)
        self.enterContext(patch.multiple(d,HOME=home,CONFIG=home/"config",STATE=home/"state",
                                         MENU=home/"menu",SYS=home/"sys",PROC=home/"proc"))
        self.query=self.enterContext(patch.object(d,"query",return_value=""))
        self.run=self.enterContext(patch.object(d.subprocess,"run"))

    def test_native_navigation_drops_actions_and_links(self):
        d.MENU.write_text("""
  "setup":{"label":"Setup"},
  "setup.region":{"label":"Region"},
  "setup.region.change":{"label":"Change","action":"run this"},
  "setup.link":{"label":"Link","target":"somewhere"},
  "system.power":{"label":"Power","action":"shutdown"}
""")
        index=d.catalog()
        self.assertEqual(list(index),["setup","setup.region"])
        self.assertEqual(index["setup.region"]["value"],"Change")
        self.assertNotIn("run this",json.dumps(index))
        self.run.assert_not_called()

    def test_stale_and_unknown_choices_cannot_write(self):
        self.query.return_value="DHCP"
        for key,prior,new in [("dns","Google","DHCP"),("dns","DHCP","bad"),("other","DHCP","Google")]:
            with self.assertRaises(ValueError): d.apply("network",key,prior,new)
        self.run.assert_not_called()

    def test_dns_readback_and_failure(self):
        self.query.side_effect=["DHCP","Google","Google","Google"]
        d.apply("network","dns","DHCP","Google")
        self.assertEqual(self.run.call_args.args[0],["omarchy-dns","Google"])
        with self.assertRaisesRegex(ValueError,"different value"):
            d.apply("network","dns","Google","DHCP")

    def test_select_first_agent_and_check_installation(self):
        with patch.object(d.shutil,"which",side_effect=lambda name: name=="codex"):
            self.query.return_value=None
            self.assertEqual(d.controls("agents")[0]["choices"],[])
            self.query.return_value=""
            self.assertEqual(d.controls("agents")[0]["choices"],["Not set","codex"])
            self.query.side_effect=["",None]
            with self.assertRaisesRegex(ValueError,"not installed"):
                d.apply("agents","agent","Not set","codex")
            self.query.assert_called_with("omarchy-default-agent","--installed","codex",failure=None)
            self.run.assert_not_called()
            self.query.side_effect=["","","codex"]
            checked=d.apply("agents","agent","Not set","codex")
            self.assertEqual(checked[0]["value"],"codex")
            self.assertEqual(self.run.call_args.args[0],["omarchy-default-agent","--select","codex"])

    def test_defaults_preflight_and_readback(self):
        commands=[]
        def fake_query(command,*args,**kwargs):
            commands.append(command)
            if command=="omarchy-default-editor": return "zeditor" if self.run.called else "subl"
            return ""
        self.query.side_effect=fake_query
        with patch.object(d.shutil,"which",side_effect=lambda name: name in {"zeditor","subl","brave"}), \
                patch.object(d,"read",return_value="") as read, patch.object(d,"catalog") as catalog, \
                patch("builtins.print") as emit:
            d.main(["defaults","editor","sublime_text","zed"])
        self.assertEqual(self.run.call_args.args[0],["omarchy-default-editor","zed"])
        self.assertEqual(commands.count("omarchy-default-editor"),2)
        page_reads=len(d.DEFAULTS.keys()-{"agent"})+len(d.MIMES)
        self.assertEqual(len(commands),1+page_reads)
        self.assertEqual(read.call_count,3)
        catalog.assert_not_called()
        rows={r["key"]:r for r in json.loads(emit.call_args.args[0])["rows"]}
        self.assertEqual(rows["editor"]["value"],"zed")
        self.assertIn("brave",rows["browser"]["choices"])

    def test_mime_unset_and_failed_reads(self):
        base=d.HOME/".local/share/applications"
        base.mkdir(parents=True)
        (base/"viewer.desktop").touch()
        (base/"mimeinfo.cache").write_text("application/pdf=viewer.desktop;bad.desktop;../other.desktop;\n")
        with patch.object(d,"read",side_effect=lambda path:path.read_text() if path.parent==base else ""):
            row=d.controls("defaults","application/pdf")[0]
            self.assertEqual(row["choices"],["Not set","viewer.desktop"])
            self.query.return_value=None
            with self.assertRaisesRegex(ValueError,"changed"):
                d.apply("defaults","application/pdf","Not set","viewer.desktop")
            self.run.assert_not_called()

    def test_services_single_user_query_and_no_duplicate_editable_units(self):
        directory=d.CONFIG/"systemd/user"
        directory.mkdir(parents=True)
        (directory/"mine.service").touch()
        personal={"unit":"mine.service","active":"active","sub":"running"}
        system={"unit":"other.service","active":"active","sub":"running"}
        self.query.side_effect=[json.dumps([personal,system]),json.dumps([system])]
        rows=d.snapshot("services")
        self.assertEqual(self.query.call_count,2)
        self.assertEqual([r["group"] for r in rows],["Personal services","User services","System services"])
        self.assertEqual(rows[0]["key"],"service:mine.service")

    def test_login_items_keep_named_editor_only(self):
        path=d.CONFIG/"hypr/autostart.lua"
        path.parent.mkdir(parents=True)
        path.write_text("local value = 2\n-- notes\nif value then\nend")
        rows=d.snapshot("startup",include_routes=False)
        self.assertEqual([row["title"] for row in rows],["Login applications"])
        self.assertEqual(rows[0]["edit"],str(path))

    def test_recent_upgrades(self):
        path=d.HOME/"pacman.log"
        self.assertEqual(d.recent_upgrades(path),[])
        latest="[2026-04-04] [ALPM] upgraded omarchy (4.0 -> 4.1)"
        path.write_text("[old] upgraded omarchy (3.9 -> 4.0)\n"+"x"*150000+"\n"+latest+"\n")
        self.assertEqual(d.recent_upgrades(path),[latest])

    def test_targeted_monitor(self):
        self.query.side_effect=lambda *cmd: {
            "hyprctl":json.dumps([{"name":"DP-1","refreshRate":120,"availableModes":["1920x1080@120.00Hz","1920x1080@60.00Hz"]},{"name":"--help"}]),
            "omarchy-hyprland-monitor-resolution":"1920x1080",
            "omarchy-hyprland-monitor-rotate":"0",
            "omarchy-hyprland-monitor-scaling":"1"
        }[cmd[0]]
        options=d.controls("outputs")
        self.assertEqual(len(options),3)
        self.assertEqual(options[0]["value"],"1920x1080@120.00")
        with self.assertRaises(ValueError):
            d.apply("outputs","resolution:DP-1",options[0]["value"],"2560x1600")
        self.run.assert_not_called()

    def test_monitor_uses_delta_and_handles_missing_core(self):
        d.PROC.mkdir()
        (d.PROC/"meminfo").write_text("MemTotal: 2048 kB\nMemAvailable: 512 kB\n")
        before=(2,{"cpu":(100,50)},[0]*4)
        after=(4,{"cpu":(200,70),"cpu1":(10,9)},[2097152,0,0,0])
        rows={r["title"]:r for r in d.monitor(before,after,True)}
        self.assertEqual(rows["Processor"]["level"],.8)
        self.assertEqual(rows["Memory"]["level"],.75)
        self.assertIsNone(rows["Core 1"]["level"])
        self.assertEqual(rows["Download"]["value"],"1.00 MiB/s")

    def test_mcp_limits_and_no_writes(self):
        with patch.object(agent_settings,"STATE",d.STATE):
            file=d.STATE/"cove/settings.json"
            file.parent.mkdir(parents=True)
            file.write_text('{"studio":{"names":{"1":"private"}},"dockSize":0.55,"wallpaper":"secret","border":"path"}')
            payload=agent_settings.result("tools/call",{"name":"cove_preferences"})
            self.assertEqual(json.loads(payload["content"][0]["text"]),{"dockSize":.55})
            self.assertIsNone(agent_settings.handle({"method":"notifications/initialized"}))
            response=agent_settings.handle({"id":4,"method":"tools/call","params":{"name":"apply"}})
            self.assertEqual(response["error"]["code"],-32602)
            self.run.assert_not_called()

    def test_favorites(self):
        studio.validate({"favorites":[0,18,24,45]})
        for picks in ([21],[46],["x"],[2,2],[True]):
            with self.assertRaises(ValueError): studio.validate({"favorites":picks})


if __name__=="__main__":
    unittest.main()

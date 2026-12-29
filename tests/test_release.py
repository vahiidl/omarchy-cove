"""Portable archive contract and dry runs. No desktop or Git commands are executed."""
import json
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
import manage
from package import FILES, SOURCE


class ReleaseTest(unittest.TestCase):
    def setUp(self):
        temp=tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        home=Path(temp.name)
        self.plugin=home/".config/omarchy/plugins/vahid.cove"
        self.state=home/".local/state/omarchy"
        self.enterContext(patch.multiple(manage, HOME=home, STATE=self.state, TARGET=self.plugin))
        self.calls=[]
        self.revision="first"
        self.dirty=""
        self.active=False
        self.enterContext(patch.object(manage, "run", self.run_fake))

    def run_fake(self,*args,**kwargs):
        self.calls.append(args)
        if args[-1]=="doctor":
            return json.dumps({"ok":True,"active":self.active})
        if args[-1]=="--porcelain":
            return self.dirty
        if args[-1]=="HEAD":
            return self.revision
        if args[:3]==("omarchy","plugin","update"):
            self.revision="second"
        if args[:3]==("omarchy","plugin","validate"):
            self.check_tree(args[-1])
        return ""

    def check_tree(self,root):
        self.assertEqual(root.name,manage.ID)
        for name in FILES:
            self.assertTrue((root/name).is_file(),name)
            self.assertEqual((root/name).read_bytes(),(ROOT/name).read_bytes())
        self.assertFalse((root/"tests").exists())

    def test_release_contract(self):
        manifest=json.loads((ROOT/"manifest.json").read_bytes())
        self.assertEqual(manifest["license"],"0BSD")
        self.assertEqual(manifest["schemaVersion"],1)
        self.assertEqual(manifest["id"],manage.ID)
        self.assertTrue(set(manifest["entryPoints"].values())<=set(FILES))
        self.assertEqual(len(set(FILES+SOURCE)),len(FILES+SOURCE))
        ui={str(p.relative_to(ROOT)) for p in (ROOT/"ui").glob("*.qml")}
        self.assertFalse(ui-set(FILES+SOURCE))
        for name in FILES+SOURCE:
            path=ROOT/name
            self.assertTrue(path.resolve()==path and path.is_file(),name)
            self.assertFalse(set(Path(name).parts)&{".git",".aws",".codex",".agents","dist","captures",".."})
        prints=[f for f in FILES if f.startswith("assets/") and f.endswith(".png")]
        self.assertEqual(len(prints),6)
        for name in prints:
            with (ROOT/name).open("rb") as stream:
                self.assertEqual(struct.unpack(">II",stream.read(24)[16:]),(3840,2160))
        self.assertEqual((ROOT/"preview.jpg").read_bytes()[:2],b"\xff\xd8")
        for name in ("preview.gif","media/settings.gif"):
            gif=(ROOT/name).read_bytes()
            self.assertIn(gif[:6],(b"GIF87a",b"GIF89a"))
            w,h=struct.unpack("<HH",gif[6:10])
            self.assertTrue(0<w*h<=40_000_000 and len(gif)<50_000_000)
        for name in ("dark","light"):
            self.assertEqual((ROOT/"media"/(name+".jpg")).read_bytes()[:2],b"\xff\xd8")
        readme=(ROOT/"README.md").read_text()
        self.assertIn('src="assets/cove.svg"',readme)
        self.assertIn('](preview.gif)](media/cove-instrumental.mp4)',readme)
        for name in ("cove-instrumental","settings"):
            video=ROOT/"media"/(name+".mp4")
            self.assertEqual(video.read_bytes()[4:8],b"ftyp")
            self.assertIn(f"(media/{name}.mp4)",readme)
            self.assertIn(f"media/{name}.mp4",FILES)

    def test_local_native_build(self):
        binary = self.state.parent/"test-binary"
        binary.parent.mkdir(parents=True,exist_ok=True)
        binary.write_bytes(b"fixture")
        binary.chmod(0o700)
        with patch.object(manage, "run") as validate:
            manage.stage_runtime(self.plugin, native_binary=binary)
            validate.assert_called_once_with("omarchy", "plugin", "validate", self.plugin)
        self.assertIn("const useBlood = true",(self.plugin/"ui/Backend.js").read_text())
        self.assertIn("const useBlood = false",(ROOT/"ui/Backend.js").read_text())
        self.assertEqual((self.plugin/"cove-native").stat().st_mode & 0o777, 0o755)
        self.assertEqual((self.plugin/"cove-native").read_bytes(), b"fixture")
        self.assertNotIn("cove-native",FILES)

    def test_profile(self):
        import importlib.util
        spec=importlib.util.spec_from_file_location("coveprofile",ROOT/"tools/profile.py")
        module=importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        proc=self.state/"proc"
        info=proc/"fdinfo"
        info.mkdir(parents=True)
        for fd in ("4","9"):
            (info/fd).write_text("drm-client-id: 12\ndrm-engine-render: 1000000 ns\n")
        gpu=module.engines(proc)
        self.assertEqual(len(gpu),1)
        end=dict(start=1,time=3,rss=28,cpu=.5,pss=None,gpu=gpu,watts=None)
        start=dict(end,time=1,rss=23,cpu=0,gpu=dict.fromkeys(gpu,0))
        result=module.compare(start,end)
        self.assertEqual(result["drm_engine_ms_per_second"],.5)
        self.assertEqual(result["cpu_one_core_percent"],25)
        self.assertEqual(result["rss_delta_mib"],5)
        with self.assertRaises(ValueError): module.compare(start,dict(end,start=2))

    def test_translations(self):
        catalogs=[json.loads((ROOT/name).read_bytes()) for name in FILES if name.startswith("i18n/")]
        self.assertEqual(len(catalogs),3)
        for catalog in catalogs:
            self.assertEqual(set(catalog),set(catalogs[0]))
            self.assertTrue(all(catalog.values()))

    def test_install_once(self):
        manage.install()
        self.check_tree(self.plugin)
        self.assertEqual(self.calls[-2:],[
            ("omarchy-shell","shell","rescanPlugins"),
            ("omarchy","plugin","enable",manage.ID,"--section","left")])
        with self.assertRaises(ValueError): manage.install()
        self.assertFalse(self.state.exists())

    def test_preflight_failure(self):
        self.active=True
        with self.assertRaises(ValueError): manage.install()
        self.assertFalse(self.plugin.exists())
        self.assertEqual(len(self.calls),1)

    def test_update_preserves_snapshot(self):
        manage.install()
        self.enterContext(patch.object(manage,"ROOT",self.plugin))
        with self.assertRaises(ValueError): manage.update()
        (self.plugin/".git").mkdir()
        (self.plugin/"original").write_text("v1")
        (self.state/"cove").mkdir(parents=True)
        pref=self.state/"cove/settings.json"
        pref.write_text('{"dockTrash":false}')
        self.dirty=" M Dock.qml"
        with self.assertRaises(ValueError): manage.update()
        self.dirty=""
        self.active=True
        manage.update()
        folder,=self.state.glob("before-cove-update-*")
        self.assertEqual(folder.stat().st_mode & 0o077,0)
        self.assertEqual((folder/self.plugin.relative_to(manage.HOME)/"original").read_text(),"v1")
        self.assertEqual((folder/pref.relative_to(manage.HOME)).read_text(),pref.read_text())
        self.assertEqual(self.calls[-1][-1],"upgrade")
        self.calls.clear()
        manage.update()
        self.assertFalse(any(args[-1]=="upgrade" for args in self.calls))


if __name__=="__main__":
    unittest.main()

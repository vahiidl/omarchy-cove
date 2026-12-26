"""Use disposable indexes. Never write to the desktop's Fontconfig directory."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import font_health as fonts


class FontTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        home = Path(tmp.name)
        self.cache = home / "fontconfig"
        self.cache.mkdir()
        self.system = home / "system"
        self.system.mkdir()
        (home / "fonts" / "omarchy").mkdir(parents=True)
        self.enterContext(patch.object(fonts, "FONTS", home / "fonts"))
        self.enterContext(patch.object(fonts, "SYSTEM", self.system))
        self.index = self.cache / (fonts.PREFIX + "12")
        self.index.write_bytes(b"bad")
        self.alias = self.cache / (fonts.PREFIX + "10")
        self.alias.symlink_to(self.index.name)
        self.fallback = self.system / self.index.name
        self.fallback.write_bytes(b"good")
        self.read = self.enterContext(patch.object(fonts, "_read", side_effect=self.probe))

    def probe(self, path):
        if path.read_bytes() == b"bad":
            return subprocess.CompletedProcess([], 1, b"", b"fc-cat: Unable to load the cache: test")
        return subprocess.CompletedProcess([], 0, b'Directory: /usr/share/fonts\n"omarchy" 0 ".dir"\n', b"")

    def test_explicit_repair_only_and_preserve_unrelated_files(self):
        old = self.cache / (fonts.PREFIX + "7")
        old.write_bytes(b"old")
        other = self.cache / "unrelated"
        other.symlink_to(self.index.name)
        self.assertEqual(fonts.inspect(self.cache)["status"], "conflict")
        self.assertEqual(self.alias.read_bytes(), b"bad")
        result = fonts.inspect(self.cache, repair=True)
        backup = Path(result["backup"])
        self.assertEqual(backup.stat().st_mode & 0o777, 0o700)
        self.assertEqual((backup / self.alias.name).read_bytes(), b"bad")
        self.assertEqual(set(self.cache.iterdir()), {old, other})
        self.assertEqual(self.fallback.read_bytes(), b"good")
        self.assertEqual(fonts.inspect(self.cache, repair=True), {"status":"clear"})

    def test_require_proven_failure_and_working_system_index(self):
        self.fallback.write_bytes(b"bad")
        self.assertEqual(fonts.inspect(self.cache, True)["status"], "unavailable")
        self.fallback.unlink()
        self.assertNotIn("backup", fonts.inspect(self.cache, True))
        self.fallback.write_bytes(b"good")
        self.index.write_bytes(b"good")
        self.assertEqual(fonts.inspect(self.cache, True)["status"], "clear")
        self.read.side_effect = subprocess.TimeoutExpired("fc-cat", 3)
        self.assertEqual(fonts.inspect(self.cache, True)["status"], "unavailable")
        self.assertEqual(self.alias.read_bytes(), b"good")

    def test_skip_external_paths(self):
        self.index.unlink()
        self.index.symlink_to(self.fallback)
        link = self.cache.parent / "redirect"
        link.symlink_to(self.cache)
        for directory in (link, self.cache, Path("relative")):
            self.assertNotIn("backup", fonts.inspect(directory, True))
        self.read.assert_not_called()

    def test_concurrent_rebuild_rolls_back_alias(self):
        def replace(path):
            result = self.probe(path)
            if path == self.fallback:
                self.index.write_bytes(b"rebuilt")
            return result
        self.read.side_effect = replace
        with self.assertRaisesRegex(ValueError, "interrupted"):
            fonts.inspect(self.cache, True)
        self.assertEqual(self.alias.read_bytes(), b"rebuilt")


if __name__ == "__main__":
    unittest.main()

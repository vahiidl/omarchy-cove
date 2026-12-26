"""Check the per-user Fontconfig index for the system font directory."""
import hashlib
import os
from pathlib import Path
import re
import stat
import struct
import subprocess
import sys
import tempfile

SYSTEM = Path("/var/cache/fontconfig")
FONTS = Path("/usr/share/fonts")
# Fontconfig names caches by directory and ABI. Ignore other architectures.
KEY = hashlib.md5(os.fsencode(FONTS), usedforsecurity=False).hexdigest()
ABI = ("le" if sys.byteorder == "little" else "be") + str(struct.calcsize("P") * 8)
PREFIX = f"{KEY}-{ABI}.cache-"


def _read(path):
    return subprocess.run(["fc-cat", "-v", path], capture_output=True, timeout=3,
                          env={**os.environ, "LC_ALL": "C"})


def _identity(path):
    s = path.lstat()
    return s.st_dev, s.st_ino, s.st_ctime_ns, s.st_size


def _check(cache):
    if cache.is_symlink() or not cache.is_absolute():
        return "unavailable", {}
    if not cache.exists():
        return "clear", {}
    if cache.stat().st_uid != os.getuid() or not cache.is_dir():
        return "unavailable", {}

    entries = {}
    aliases = {}
    for path in cache.glob(PREFIX + "*"):
        if not path.name[len(PREFIX):].isdigit():
            continue
        info = path.lstat()
        if info.st_uid != os.getuid():
            continue
        if stat.S_ISLNK(info.st_mode):
            aliases[path] = (_identity(path), os.readlink(path))
            continue
        fallback = SYSTEM / path.name
        if not stat.S_ISREG(info.st_mode) or fallback.is_symlink() or not fallback.is_file():
            continue
        identity = _identity(path)
        result = _read(path)
        if result.returncode == 0:
            continue
        if result.returncode != 1 or b"Unable to load the cache:" not in result.stderr:
            return "unavailable", {}
        system = _read(fallback)
        if (system.returncode or not system.stdout.startswith(b"Directory: /usr/share/fonts\n")
                or not any((FONTS / os.fsdecode(name)).is_dir() for name in
                           re.findall(rb'^"([^"/]+)" 0 "\.dir"$', system.stdout, re.M))):
            return "unavailable", {}
        entries[path] = identity
    if not entries:
        return "clear", {}
    links = {link: identity for link, (identity, dest) in aliases.items()
             if dest in {path.name for path in entries}}
    return "conflict", {**links, **entries}


def inspect(cache, repair=False):
    """Only explicit repair may move a rejected duplicate and its direct aliases."""
    try:
        status, files = _check(cache)
    except (OSError, subprocess.TimeoutExpired):
        return {"status": "unavailable"}
    if not files:
        return {"status": status}
    if not repair:
        return {"status": status, "action": "Run cove.py repair-fonts", "files": [p.name for p in files]}

    backup = Path(tempfile.mkdtemp(prefix="cove-font-backup-", dir=cache.parent))
    moved = []
    try:
        for path, identity in files.items():
            if _identity(path) != identity:
                raise ValueError("Font cache changed during inspection")
            path.rename(backup / path.name)
            moved.append(path)
    except Exception as error:
        for path in reversed(moved):
            if not os.path.lexists(path):
                (backup / path.name).rename(path)
        raise ValueError(f"Font repair interrupted. Check {backup}") from error
    return {"status": "repaired", "backup": str(backup), "files": [p.name for p in moved]}

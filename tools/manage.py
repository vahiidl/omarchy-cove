"""Install from an unpacked release or update a native Omarchy checkout."""
import ctypes
import hashlib
import os
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile

from package import FILES, ROOT

HOME = Path.home()
ID = "vahid.cove"
TARGET = HOME / ".config/omarchy/plugins" / ID
STATE = HOME / ".local/state/omarchy"


def run(*args, capture=False):
    return subprocess.run(args, check=True, text=True, stdout=subprocess.PIPE if capture else None).stdout


def preflight(root):
    reply = json.loads(run(sys.executable, "-B", root / "cove.py", "doctor", capture=True))
    if not reply.get("ok"):
        raise ValueError("Check desktop compatibility before installing.")
    return reply


def stage_runtime(stage, *, native_binary=None):
    for name in FILES:
        source = ROOT / name
        if source.resolve() != source or not source.is_file():
            raise ValueError(f"Missing file or link in archive: {name}")
        (stage / name).parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, stage / name)
    switch = stage/"ui/Backend.js"
    backend = switch.read_text()
    if native_binary is not None:
        if backend.count("const useBlood = false") != 1:
            raise ValueError("Build from the portable checkout.")
        switch.write_text(backend.replace("const useBlood = false","const useBlood = true"))
    elif "const useBlood = true" in backend:
        native_binary = ROOT/"cove-native"
    if native_binary is not None:
        if (native_binary.resolve() != native_binary or not native_binary.is_file()
                or not os.access(native_binary, os.X_OK)):
            raise ValueError("Rebuild the local Blood helper before staging.")
        shutil.copyfile(native_binary, stage/"cove-native")
        (stage/"cove-native").chmod(0o755)
    run("omarchy", "plugin", "validate", stage)


def install():
    if TARGET.is_symlink() or TARGET.exists():
        raise ValueError("Cove is already installed. No files replaced.")
    report = preflight(ROOT)
    if report["active"]:
        raise ValueError("An active Cove record already exists. Recover the previous installation first.")
    TARGET.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=TARGET.parent.parent) as temp:
        stage = Path(temp) / ID
        stage_runtime(stage)
        stage.rename(TARGET)
    run("omarchy-shell", "shell", "rescanPlugins")
    run("omarchy", "plugin", "enable", ID, "--section", "left")
    print("Select Set up Cove on the bar. Apply only after reviewing the preview.")


def backup():
    STATE.mkdir(parents=True, exist_ok=True)
    folder = Path(tempfile.mkdtemp(prefix="before-cove-update-", dir=STATE))
    for src in (TARGET, STATE/"cove", HOME/".config/omarchy/shell.json",
                HOME/".config/hypr/hyprland.lua", HOME/".config/omarchy/themes/cove-light",
                HOME/".config/omarchy/themes/cove-dark"):
        dest = folder / src.relative_to(HOME)
        dest.parent.mkdir(parents=True, exist_ok=True)
        if src.is_symlink():
            raise ValueError(f"Review the link at {src} before updating.")
        if src.is_dir():
            shutil.copytree(src, dest, symlinks=True)
        elif src.is_file():
            shutil.copy2(src, dest)
    print("Private backup saved in", folder, flush=True)
    return folder


def fingerprint(root):
    digest=hashlib.sha256()
    for path in sorted(root.rglob("*")):
        if path.is_symlink() or not (path.is_dir() or path.is_file()):
            raise ValueError(f"Review the link or special file at {path} before updating.")
        if path.is_file():
            digest.update(os.fsencode(path.relative_to(root))+b"\0")
            digest.update(hashlib.sha256(path.read_bytes()).digest())
    return digest.hexdigest()


def checkout():
    if TARGET.is_symlink() or ROOT != TARGET.resolve() or not (TARGET/".git").is_dir():
        raise ValueError("Run update inside the installed Git-managed plugin.")
    def git(*args):
        return run("git", "-C", TARGET, *args, capture=True).strip()
    if git("status", "--porcelain"):
        raise ValueError("Save your local plugin edits before updating.")
    return git("rev-parse","HEAD")


def journal():
    return STATE/"cove-update-pending.json"


def begin(kind,before,after=""):
    path=journal()
    if path.exists() or path.is_symlink():
        raise ValueError("An update is pending. Run tools/manage.py resume from the same release.")
    preflight(TARGET)
    folder=backup()
    data=dict(kind=kind,before=before,after=after,backup=folder.name)
    # Complete the file before publishing the pending marker. A second update
    # cannot take over an interrupted update's journal.
    marker=folder/"pending.json"
    marker.write_text(json.dumps(data))
    os.link(marker,path)


def resume():
    path=journal()
    if path.is_symlink() or not path.is_file():
        raise ValueError("No regular pending Cove update record found.")
    info=json.loads(path.read_bytes())
    if not isinstance(info,dict) or info.get("kind") not in ("manual","native") or not info.get("before"):
        raise ValueError("Review the pending update record and private backup.")
    if info["kind"]=="native":
        current=checkout()
    else:
        if TARGET.resolve()!=TARGET or not TARGET.is_dir():
            raise ValueError("Review the installed plugin folder.")
        current=fingerprint(TARGET)
        if current not in (info["before"],info["after"]):
            raise ValueError("Installed plugin files changed. Compare with the private backup first.")
    if current==info["before"]:
        print("No version change. Preferences untouched.")
    else:
        run("omarchy","plugin","validate",TARGET)
        if preflight(TARGET)["active"]:
            run(sys.executable,"-B",TARGET/"cove.py","upgrade")
        print("Cove updated. Your saved settings are in place.")
    path.unlink()


def update():
    begin("native",checkout())
    run("omarchy","plugin","update",ID)
    resume()


# Runtime tree digests cover both file names and bytes. Never overlay a
# checkout, a custom build, or local edits with a manual release.
# The first local 0.23.2 build predates the new gallery and manual.
PREVIOUS={"e3fce39fed3cdf106a877e7fc717ff0a3142a84d36fdc2ac41a9cef5fcce4b94",
          "5949bf9a2576578293914c29b621c8d65e3d870b6e4bba052d6d438c902c5b1f",
          "b247bb1d6fbe088d1cc135ed95af1129f180ca8170a5264f9469acd1510e7b1c",
          "c0aa63de22aafcb7916591e45cd8e73920a8a5fc34694d7fcc502b79cf085c7e",
          "0109ed7ba047e60d2a5d2c72d103633de69dd84aec235d60ece86785b05f33e4",
          "844675283bcbf58d56bb1b3bf6e7e33bcc5dac8385b853589abb6a8f6eb72adb",
          "af44311f0a84ba5b88da0db887939fd1297e0c1f5bbd4f52e207c273efcb6493",
          "304d9a41e99154ca38e2a84c61d123c7ad68bee98e1faad251b6c67e2b6f3aec",
          "3c346661d70235c20e63787995c9b18e6466ef297e42d9bae9d9414f7179512e",
          "429e2bcf0d5717a1cd81930ef7477cbd19df0916e8e74769c9a3440c4c807487",
          "7ad06827138683eb80ad797ef01ab8f399eb9bbdb5c193adcfce0f1b80c1ea30",
          "2fcbdcabf972a0adbfc7b9b8b9467275d7b3d4d662e6d0f3684b4026e21b3f5f",
          "d9693fb2caef5f47c9b3e6395265ed7f99e4aecdb0005053440b6f3d05561723",
          "9aa826eaff5ceeffdbb9da213f906844dfdfd4eaf18cc94595ef3b55a2cafbee",
          "53bb235153a7e5b2851f9abae0f4620f570c104aad2293f4b418bbb2bb001da6",
          "486742c8dc16ed351d8d73fbb4c22bdac7d92a150075c98ca9cb17928761b2dc",
          "03f07e90c66471b9c0f659b24feb6538d294f462376fab65f9003c7f0d738b69",
          "fb0cfacadc70ae78fd4634b8b0970293fd9f3e367c9fda3ebdee6d893e72c568"}


def update_local():
    if ROOT==TARGET.resolve() or TARGET.resolve()!=TARGET or not TARGET.is_dir():
        raise ValueError("Run update-local from the new unpacked release with a regular installation.")
    if (TARGET/".git").exists():
        raise ValueError("Use the native update command for a checkout.")
    before=fingerprint(TARGET)
    if before not in PREVIOUS:
        raise ValueError("Expected an unmodified supported Cove build. Compare your local files before updating.")
    preflight(ROOT)
    with tempfile.TemporaryDirectory(dir=TARGET.parent.parent) as temp:
        stage=Path(temp)/ID
        stage_runtime(stage)
        # Preserve empty sandbox mount points so entering the workspace
        # does not retrigger the shell's plugin watcher on every command.
        for name in (".agents",".aws",".codex"):
            directory=TARGET/name
            if not directory.is_symlink() and directory.is_dir() and not any(directory.iterdir()):
                (stage/name).mkdir(mode=0o700)
        begin("manual",before,fingerprint(stage))
        if fingerprint(TARGET)!=before:
            raise ValueError("Files changed during staging. Review the private backup.")
        # Both directories are on the same filesystem. An interruption leaves
        # a whole, identifiable plugin on either side of the swap.
        libc=ctypes.CDLL(None,use_errno=True)
        if libc.renameat2(-100,os.fsencode(stage),-100,os.fsencode(TARGET),2)!=0:
            error=ctypes.get_errno()
            raise OSError(error,os.strerror(error))
    resume()

if __name__ == "__main__":
    try:
        if sys.argv[1:] == ["install"]:
            install()
        elif sys.argv[1:] == ["update"]:
            update()
        elif sys.argv[1:] == ["update-local"]:
            update_local()
        elif sys.argv[1:] == ["resume"]:
            resume()
        else:
            raise SystemExit("Usage: python3 -B tools/manage.py install | update | update-local | resume")
    except (OSError, ValueError, subprocess.CalledProcessError) as error:
        if getattr(error, "stdout", None):
            print(error.stdout.strip(), file=sys.stderr)
        raise SystemExit(str(error))

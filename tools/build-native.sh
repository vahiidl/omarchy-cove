#!/usr/bin/env bash
# Build outside the installed plugin. No runtime downloads or shell reloads.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p dist
(
    cd native
    blood test --release
    blood check
    blood lint
    BLOOD_CPU=generic blood build --release -o ../dist/cove-native
)
python3 -B tests/native.py
python3 -B - <<'PY'
from pathlib import Path
import sys
import tempfile

sys.path.insert(0, "tools")
from manage import ROOT, stage_runtime

with tempfile.TemporaryDirectory(dir=ROOT/"dist") as temp:
    stage = Path(temp)/"vahid.cove"
    stage_runtime(stage, native_binary=ROOT/"dist/cove-native")
    dest = ROOT/"dist/native"
    dest.mkdir(exist_ok=True)
    if (dest/"vahid.cove").exists():
        (dest/"vahid.cove").rename(Path(temp)/"previous")
    stage.rename(dest/"vahid.cove")
PY
echo "Validated dist/native/vahid.cove"

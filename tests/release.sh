#!/usr/bin/env bash
# Full local gate. The nested compositor needs a readable render node.
set -euo pipefail
cd "$(dirname "$0")/.."
bash tests/check.sh
bash tests/dock-smoke.sh --icons --status
for mode in welcome lock icons mixer privacy context windows bar service launcher menu multi actions overview; do
    bash tests/dock-smoke.sh "--$mode"
done
bash tests/dock-smoke.sh
bash tests/hyprland-smoke.sh
version=$(python3 -B -c 'import json; print(json.load(open("manifest.json"))["version"])')
temp=$(mktemp -d)
trap 'rm -rf -- "$temp"' EXIT
for pass in 1 2; do
    python3 -B tools/package.py
    python3 -B tools/package.py --source
    if [[ "$pass" == 1 ]]; then
        cp "dist/cove-$version.tar.gz.sha256" "dist/cove-$version-source.tar.gz.sha256" "$temp/"
    fi
done
(cd dist; sha256sum -c "$temp/"*.sha256)
tar -xzf "dist/cove-$version-source.tar.gz" -C "$temp"
(cd "$temp/vahid.cove"; bash tests/check.sh; python3 -B tools/package.py)
cmp "dist/cove-$version.tar.gz" "$temp/vahid.cove/dist/cove-$version.tar.gz"

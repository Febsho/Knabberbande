#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R GodotGame "$work/"
sed -i '/if "--join"/a\	photo()' "$work/GodotGame/Main.gd"
cat Studio/studio.gd >> "$work/GodotGame/Main.gd"
export XDG_DATA_HOME="$work/data"
godot --path "$work/GodotGame" --import
godot --path "$work/GodotGame"
mkdir -p Studio/Renders
find "$work/data" -type f -name '*.png' -exec cp {} Studio/Renders/ \;

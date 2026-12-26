#!/usr/bin/env bash
# Renders the current game scenes to Studio/Renders. Without a display it uses xvfb.
# bash Studio/render.sh [title graben katze freunde laden laibe fahrt]
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p Studio/Renders
out="$PWD/Studio/Renders"
script="$PWD/Studio/studio.gd"
run=(godot)
[ -n "${DISPLAY:-}" ] || run=(xvfb-run -a -s "-screen 0 1280x720x24" godot)
[ $# -gt 0 ] || set -- title graben katze freunde laden laibe fahrt
for scene in "$@"; do
	"${run[@]}" --path GodotGame --audio-driver Dummy --fixed-fps 60 --script "$script" -- "$out" "$scene" > "$out/$scene.log" 2>&1 &
	sleep 1
done
wait

#!/usr/bin/env bash
# Runs all game tests in parallel, including a real host and guest over UDP.
set -uo pipefail
cd "$(dirname "$0")/../GodotGame"
export XDG_DATA_HOME="$(mktemp -d)"
trap 'rm -rf "$XDG_DATA_HOME"' EXIT
t() { timeout 240 godot --headless --fixed-fps 60 --script res://Tests.gd -- $1 > "$XDG_DATA_HOME/$1.log" 2>&1; echo "exit $?" >> "$XDG_DATA_HOME/$1.log"; }
t rules & t run & t server & (sleep 2; t client) & wait
bad=0
for n in rules run server client; do
	echo "== $n"; grep -vE '^$|Godot Engine|leaked|still in use|at: (clear|cleanup)' "$XDG_DATA_HOME/$n.log"
	grep -q "PASS $n" "$XDG_DATA_HOME/$n.log" && ! grep -q "SCRIPT ERROR" "$XDG_DATA_HOME/$n.log" || bad=1
done
[ "$(grep -h HASH "$XDG_DATA_HOME"/{server,client}.log | sort -u | wc -l)" = 1 ] || { echo "FAIL: host and guest cheese differ"; bad=1; }
exit $bad

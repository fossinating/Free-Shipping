#!/usr/bin/env bash
# Checks the repo layout CI relies on, and that the res:// case check works on
# the Godot 4 project in game/. Usage: bash tests/test_ci_checks.sh
set -uo pipefail
cd "$(dirname "$0")/.."
fails=0
ok()   { echo "ok   - $1"; }
fail() { echo "FAIL - $1"; fails=$((fails+1)); }

# The Godot 4 project is in game/; the old Godot 3 project is gone from the root.
[ -f game/project.godot ] && ok "game/project.godot exists" || fail "game/project.godot exists"
[ ! -e project.godot ] && ok "no Godot 3 project.godot at the root" || fail "no Godot 3 project.godot at the root"
[ ! -e ci ] && ok "ci/ template copies are gone" || fail "ci/ template copies are gone"

# CI reads the Godot version from .godot-version: it must be 4.6.
v=$(tr -d ' \r\n' < .godot-version 2>/dev/null)
[ "$v" = "4.6" ] && ok ".godot-version is 4.6" || fail ".godot-version is 4.6 (got '$v')"

# The playtest build exports presets named exactly Windows, Linux and Web.
for p in Windows Linux Web; do
  if grep -qx "name=\"$p\"" game/export_presets.cfg; then ok "preset $p in game/export_presets.cfg"
  else fail "preset $p in game/export_presets.cfg"; fi
done

# The case check passes on game/ ...
if out=$(bash tests/check_res_paths.sh game 2>&1); then ok "check_res_paths.sh game passes"
else fail "check_res_paths.sh game passes"; echo "$out" | sed 's/^/       /'; fi

# ... and still catches a case mismatch.
tmp=$(mktemp -d)
git -C "$tmp" init -q
mkdir "$tmp/scripts"
echo 'extends Node' > "$tmp/scripts/Thing.gd"
printf '[ext_resource path="res://scripts/thing.gd"]\n' > "$tmp/main.tscn"
git -C "$tmp" add -A
if out=$(bash tests/check_res_paths.sh "$tmp" 2>&1); then
  fail "check_res_paths.sh catches a case mismatch"
elif echo "$out" | grep -q 'CASE MISMATCH'; then
  ok "check_res_paths.sh catches a case mismatch"
else
  fail "check_res_paths.sh catches a case mismatch (said: $out)"
fi
rm -rf "$tmp"

if [ "$fails" = 0 ]; then echo "all CI checks pass"; else echo "$fails failed"; exit 1; fi

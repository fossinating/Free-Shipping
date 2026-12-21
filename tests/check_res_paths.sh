#!/usr/bin/env bash
# Fails when a res:// path doesn't match a file's exact case (or is missing).
# Windows/macOS ignore case; Linux (and CI exports) don't.
# Usage: tests/check_res_paths.sh [project_dir]   (default: game, the Godot 4 project)
set -euo pipefail
cd "${1:-game}"
fail=0
paths=$(git ls-files -z -- '*.tscn' '*.tres' '*.gd' '*.import' '*.cfg' project.godot \
  | grep -zv -e '^\.claude/' -e '^exports/' \
  | xargs -0 -r grep -h -o 'res://[^"'"'"' ]*' 2>/dev/null \
  | sed 's#^res://##' | grep -v -e '^\.import/' -e '^\.godot/' | sort -u || true)
n=0
while IFS= read -r p; do
  [ -z "$p" ] && continue
  n=$((n+1))
  if [ ! -e "$p" ]; then
    match=$(find . -path ./.git -prune -o -ipath "./$p" -print | head -n1)
    if [ -n "$match" ]; then
      echo "CASE MISMATCH: res://$p (file is $match)"
    else
      echo "MISSING: res://$p"
    fi
    fail=1
  fi
done <<< "$paths"
if [ "$fail" -eq 1 ]; then exit 1; fi
echo "OK: $n res:// paths checked"

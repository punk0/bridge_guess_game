#!/usr/bin/env bash
# Records a round preview (style_test/run_view.tscn) to an MP4.
# Usage: tools/record_run.sh <out.mp4> key=value...
#   tools/record_run.sh brook_t2.mp4 file=brook tier=2 seed=7
#   tools/record_run.sh pick.mp4 file=brook load=4 ids=brook-1a2b3c4d,brook-...
set -euo pipefail
GODOT="${GODOT:-/home/nuno/programs/godot/Godot_v4.8-stable_linux.x86_64}"
out="$(realpath -m "$1")"
shift
dir="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
"$GODOT" --path "$dir" --write-movie "$tmp/run.avi" --fixed-fps 60 res://style_test/run_view.tscn -- "$@" >/dev/null 2>&1
ffmpeg -v error -y -i "$tmp/run.avi" -vf "scale=780:-2" -c:v libx264 -pix_fmt yuv420p -crf 24 "$out"
rm -rf "$tmp"
echo "$out"

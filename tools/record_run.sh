#!/usr/bin/env bash
# Records four designs on one run of a scenario to an MP4.
# Usage: tools/record_run.sh <out.mp4> <designs file, e.g. brook> <run 1-3> [id,id,id,id]
set -euo pipefail
GODOT="${GODOT:-/home/nuno/programs/godot/Godot_v4.8-stable_linux.x86_64}"
out="$(realpath -m "$1")"
dir="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
args=("file=$2" "run=$3")
[ $# -ge 4 ] && args+=("ids=$4")
"$GODOT" --path "$dir" --write-movie "$tmp/run.avi" --fixed-fps 60 res://style_test/run_view.tscn -- "${args[@]}" >/dev/null 2>&1
ffmpeg -v error -y -i "$tmp/run.avi" -vf "scale=780:-2" -c:v libx264 -pix_fmt yuv420p -crf 24 "$out"
rm -rf "$tmp"
echo "$out"

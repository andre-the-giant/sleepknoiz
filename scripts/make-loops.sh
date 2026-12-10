#!/bin/sh
# Cuts candidate loops from the source recordings listed in scripts/loops/manifest.tsv.
# Sources stay outside the repo (SOURCES, default ~/SleepknoizSources). Output goes to
# $SOURCES/loops: <id>.m4a (app-ready, AAC), preview/<id>.m4a (the loop twice, seam in the
# middle) and index.html to listen and choose. Optional argument: only ids containing it.
# Only the first 15 minutes of a source are read. Needs ffmpeg (decodes Ogg / FLAC / MP3) and afconvert.
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SOURCES="${SOURCES:-$HOME/SleepknoizSources}"
OUT="$SOURCES/loops"
WORK="${TMPDIR:-/tmp}/sleepknoiz-loops"
FILTER="${1:-}"
mkdir -p "$OUT/preview" "$WORK"
command -v ffmpeg >/dev/null || { echo "ffmpeg is required (brew install ffmpeg)"; exit 1; }

TOOL="$WORK/LoopMaker"
if [ ! -x "$TOOL" ] || [ "$ROOT/scripts/loops/LoopMaker.swift" -nt "$TOOL" ]; then
  swiftc -O -o "$TOOL" "$ROOT/scripts/loops/LoopMaker.swift"
fi

frames() { # frames in a file, decoded to float
  afconvert -f WAVE -d LEF32 "$1" "$WORK/check.wav" >/dev/null
  bytes=$(afinfo "$WORK/check.wav" | awk '/audio bytes/ {print $3}')
  ch=$(afinfo "$WORK/check.wav" | awk '/Data format/ {print $3}')
  echo $((bytes / 4 / ch))
}

grep -v '^#' "$ROOT/scripts/loops/manifest.tsv" | while IFS="$(printf '\t')" read -r id src length mode start gain chans credit; do
  [ -n "$id" ] || continue
  case "$id" in *"$FILTER"*) ;; *) continue ;; esac
  echo "$id"
  ffmpeg -nostdin -v error -y -t 900 -i "$SOURCES/$src" -ar 48000 -c:a pcm_f32le "$WORK/src.wav"
  "$TOOL" "$WORK/src.wav" "$WORK/out.wav" "$WORK/preview.wav" "$length" "$mode" "$start" "$gain" "$chans"
  rate=128000; [ "$chans" = mono ] && rate=64000
  afconvert -f m4af -d aac -b "$rate" -q 127 "$WORK/out.wav" "$OUT/$id.m4a"
  afconvert -f m4af -d aac -b 192000 -q 127 "$WORK/preview.wav" "$OUT/preview/$id.m4a"
  want=$(frames "$WORK/out.wav"); got=$(frames "$OUT/$id.m4a")
  [ "$want" = "$got" ] || echo "  WARNING: AAC length $got frames, expected $want (not gapless)"
  printf '%s\t%s\t%s\n' "$id" "$credit" "$(du -h "$OUT/$id.m4a" | cut -f1)" >> "$WORK/done.tsv.new"
done

# Listening page.
"$ROOT/scripts/loops/make-index.sh" "$ROOT/scripts/loops/manifest.tsv" "$OUT"
rm -f "$WORK/done.tsv.new" "$WORK/src.wav" "$WORK/check.wav"
echo "Listen: $OUT/index.html"

#!/bin/sh
# Copies the chosen loops from ~/SleepknoizSources/loops into the app and rewrites the
# table in docs/SOUND_LICENSES.md, both from scripts/loops/install.tsv.
# Sound files not listed in install.tsv are removed from Sleepknoiz/Resources/Sounds.
# Catalog.json and Localizable.xcstrings are edited by hand (ids, names and symbols are in install.tsv).
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOOPS="${SLEEPKNOIZ_SOURCES:-$HOME/SleepknoizSources}/loops"
SOUNDS="$ROOT/Sleepknoiz/Resources/Sounds"
TABLE="$ROOT/scripts/loops/install.tsv"
LICENSES="$ROOT/docs/SOUND_LICENSES.md"
TAB="$(printf '\t')"

grep -v '^#' "$TABLE" | while IFS="$TAB" read -r id loop _; do
  [ -n "$id" ] || continue
  [ -f "$LOOPS/$loop.m4a" ] || { echo "missing loop: $LOOPS/$loop.m4a"; exit 1; }
done || exit 1

for f in "$SOUNDS"/*.m4a; do
  [ -e "$f" ] || continue
  name=$(basename "$f" .m4a)
  cut -f1 "$TABLE" | grep -qx "$name" || { rm "$f"; echo "removed $name.m4a"; }
done

grep -v '^#' "$TABLE" | while IFS="$TAB" read -r id loop _; do
  [ -n "$id" ] || continue
  cp "$LOOPS/$loop.m4a" "$SOUNDS/$id.m4a"
done

# Keep the text above the table, rewrite the table.
head=$(awk '/^\| App name \|/ {exit} {print}' "$LICENSES")
{
  printf '%s\n' "$head"
  echo "| App name | File | Source site | Original URL | Author | License |"
  echo "|---|---|---|---|---|---|"
  grep -v '^#' "$TABLE" | while IFS="$TAB" read -r id loop pack symbol en fr site url author license; do
    [ -n "$id" ] || continue
    echo "| $en | $id.m4a | $site | $url | $author | $license |"
  done
} > "$LICENSES.new"
mv "$LICENSES.new" "$LICENSES"

echo "Installed $(grep -vc '^#' "$TABLE") sounds, $(du -sh "$SOUNDS" | cut -f1) in Sounds/."

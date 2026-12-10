#!/bin/sh
# Build gate: every file in Sleepknoiz/Resources/Sounds needs a valid row in
# docs/SOUND_LICENSES.md. Release builds also refuse "Placeholder" rows.
# Runs as a build phase (errors show in Xcode) and from the command line:
#   CONFIGURATION=Release scripts/check-sound-licenses.sh
set -eu
ROOT=${SRCROOT:-$(cd "$(dirname "$0")/.." && pwd)}
TABLE="$ROOT/docs/SOUND_LICENSES.md"
SOUNDS="$ROOT/Sleepknoiz/Resources/Sounds"
CONFIG=${CONFIGURATION:-Debug}

if [ ! -f "$TABLE" ]; then echo "error: $TABLE is missing"; exit 1; fi

FILES=$(cd "$SOUNDS" 2>/dev/null && ls -1 | grep -Ei '\.(m4a|caf|wav|mp3|aif|aiff)$' || true)

printf '%s\n' "$FILES" | awk -v table="$TABLE" -v config="$CONFIG" '
function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
BEGIN {
  allowed["CC0"] = 1; allowed["Public domain"] = 1; allowed["CC BY 3.0"] = 1; allowed["CC BY 4.0"] = 1
  allowed["Pixabay Content License"] = 1; allowed["Sonniss GDC (royalty-free)"] = 1
  errors = 0; header = 0
  while ((getline line < table) > 0) {
    if (line !~ /^[ \t]*\|/) { if (header && rows > 0) break; continue }
    n = split(line, cells, "|")
    if (!header) {
      for (i = 2; i < n; i++) {
        c = tolower(trim(cells[i]))
        if (c == "file") fcol = i; else if (c == "license") lcol = i
        else if (c == "original url") ucol = i; else if (c == "author") acol = i
      }
      if (fcol && lcol) header = 1
      continue
    }
    if (trim(cells[2]) ~ /^[-: ]+$/) continue
    rows++
    file = trim(cells[fcol]); lic = trim(cells[lcol]); url = trim(cells[ucol]); author = trim(cells[acol])
    if (file in seen) { print "error: " file " has more than one row in SOUND_LICENSES.md"; errors++ }
    seen[file] = 1
    if (lic == "Placeholder") {
      if (config == "Release") { print "error: " file " is still a placeholder: Release builds cannot ship it"; errors++ }
      else placeholders++
    } else if (!(lic in allowed)) { print "error: " file " has a license that is not allowed: " lic; errors++ }
    if (url == "") { print "error: " file " has no URL in SOUND_LICENSES.md"; errors++ }
    if (author == "") { print "error: " file " has no author in SOUND_LICENSES.md"; errors++ }
  }
  if (!header) { print "error: no license table found in " table; errors++ }
}
NF { if (!($0 in seen)) { print "error: " $0 " has no row in docs/SOUND_LICENSES.md"; errors++ }; count++ }
END {
  if (placeholders > 0) print "warning: " placeholders " sound(s) are placeholders. A Release build will fail until they are replaced."
  if (errors > 0) exit 1
  print "Sound licenses OK: " count " file(s), " config
}'

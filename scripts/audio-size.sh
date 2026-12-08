#!/bin/sh
# Reports the bundled audio: one line per file, then the total.
set -eu
cd "$(dirname "$0")/../Sleepknoiz/Resources/Sounds"
ls -1 | grep -Ei '\.(m4a|caf|wav|mp3)$' | while read -r f; do
  printf '%8s  %s\n' "$(du -h "$f" | cut -f1)" "$f"
done
printf '%s\n' "--------"
printf '%8s  total (%s files)\n' "$(du -ch -- *.m4a 2>/dev/null | tail -1 | cut -f1)" "$(ls -1 | grep -Eic '\.(m4a|caf|wav|mp3)$')"

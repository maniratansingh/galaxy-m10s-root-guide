#!/bin/zsh
# Apply debloat list to connected device: pm uninstall --user 0 (reversible, no root, no wipe)
set -u
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
DIR="${0:A:h}"
LIST="$DIR/phase1-list.txt"
OUT="$DIR/removed-phase1.txt"
LOG="$DIR/removed-phase1.log"
: > "$OUT"; : > "$LOG"

while IFS= read -r line; do
  pkg="${line%%#*}"
  pkg="${pkg//[[:space:]]/}"
  [ -z "$pkg" ] && continue
  res=$(adb shell "pm uninstall -k --user 0 $pkg" </dev/null 2>&1 | tr -d '\r' | grep -v '^$' | tail -1)
  echo "$pkg -> $res" | tee -a "$LOG"
  if [[ "$res" == Success* ]]; then
    echo "$pkg" >> "$OUT"
  fi
done < "$LIST"
echo "---"
echo "removed: $(wc -l < "$OUT" | tr -d ' ')"

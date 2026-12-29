#!/bin/zsh
# Usage: ./remove-phase.sh phase2-perf-list.txt removed-phase2.txt
set -u
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
DIR="${0:A:h}"
LIST="$DIR/$1"
OUT="$DIR/$2"
LOG="${2%.txt}.log"
: > "$OUT"; : > "$LOG"
while IFS= read -r line; do
  pkg="${line%%#*}"
  pkg="${pkg//[[:space:]]/}"
  [ -z "$pkg" ] && continue
  res=$(adb shell "pm uninstall -k --user 0 $pkg" </dev/null 2>&1 | tr -d '\r' | grep -v '^$' | tail -1)
  echo "$pkg -> $res" | tee -a "$LOG"
  [[ "$res" == Success* ]] && echo "$pkg" >> "$OUT"
done < "$LIST"
echo "---"; echo "removed: $(wc -l < "$OUT" | tr -d ' ')"

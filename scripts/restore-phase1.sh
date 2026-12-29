#!/bin/zsh
# Restore all Phase-1 debloated packages for user 0 (no root needed)
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
DIR="${0:A:h}"
while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  r=$(adb shell "cmd package install-existing --user 0 $pkg" </dev/null 2>&1 | tr -d "" | grep -v "^$" | tail -1)
  echo "$pkg -> $r"
done < "$DIR/removed-phase1.txt"

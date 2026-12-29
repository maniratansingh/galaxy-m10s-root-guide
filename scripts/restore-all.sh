#!/bin/zsh
# Undo ALL debloat (phases 1-3) and re-enable disabled packages. No root needed.
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
DIR="${0:A:h}"
cat "$DIR/removed-phase1.txt" "$DIR/removed-phase2.txt" "$DIR/removed-phase3.txt" | sort -u | while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  r=$(adb shell "cmd package install-existing --user 0 $pkg" </dev/null 2>&1 | tr -d '\r' | grep -v '^$' | tail -1)
  echo "$pkg -> $r"
done
adb shell 'pm enable com.samsung.android.game.gos' </dev/null

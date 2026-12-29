#!/bin/zsh
# Re-apply performance tuning (75% render res, 0.5x animations, no bg wifi/bt scanning)
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
adb shell 'wm size 540x1170; wm density 210; settings put global window_animation_scale 0.5; settings put global transition_animation_scale 0.5; settings put global animator_duration_scale 0.5; settings put secure wifi_scan_always_enabled 0; settings put secure bluetooth_scan_always_enabled 0' </dev/null
echo "tuning applied (540x1170 @ 210dpi, 0.5x animations, scanning off)"

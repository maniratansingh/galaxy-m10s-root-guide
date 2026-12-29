#!/bin/zsh
# Revert display/performance tuning to stock (debloat stays as is)
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
adb shell 'wm size reset; wm density reset; settings put global window_animation_scale 1.0; settings put global transition_animation_scale 1.0; settings put global animator_duration_scale 1.0; settings put secure wifi_scan_always_enabled 1; settings put secure bluetooth_scan_always_enabled 1' </dev/null
echo "tuning reverted to stock"

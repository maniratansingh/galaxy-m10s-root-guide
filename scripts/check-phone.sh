#!/bin/zsh
# Quick status check: is the Samsung visible to this Mac, and in which mode?
export PATH="$PATH:$HOME/Library/Android/sdk/platform-tools"
export ANDROID_USER_HOME="$HOME/.android"

echo "== adb =="
adb devices -l 2>/dev/null | grep -v '^$'

echo
echo "== Samsung USB devices (vendor 04e8) =="
ioreg -p IOUSB -c IOUSBHostDevice -r -w0 -l 2>/dev/null | grep -E '"USB Product Name"|"USB Vendor Name"|"idVendor"|"idProduct"|"USB Serial Number"' | paste - - - - - 2>/dev/null | grep -i -E 'samsung|04e8' || echo "none found"

echo
echo "== All USB products currently attached =="
ioreg -p IOUSB -c IOUSBHostDevice -r -w0 -l 2>/dev/null | grep -E '"USB Product Name"' | sed 's/.*= //'

#!/system/bin/sh
# Runs as root (adb reboot recovery -> Magisk boot). Installs customisation pack.
echo "== install magisk modules =="
magisk --install-module /data/local/tmp/gms_1.9.2.zip 2>&1 | tail -1
magisk --install-module /data/local/tmp/LSPosed-v2.2.3-7982-release.zip 2>&1 | tail -1

echo "== enable zygisk =="
magisk --sqlite "REPLACE INTO settings (key,value) VALUES('zygisk',1)"
magisk --sqlite "SELECT * FROM settings"

echo "== hosts adblock module =="
mkdir -p /data/adb/modules/hosts_adblock/system/etc
cp /data/local/tmp/hosts /data/adb/modules/hosts_adblock/system/etc/hosts
cat > /data/adb/modules/hosts_adblock/module.prop <<'EOF'
id=hosts_adblock
name=AdBlock Hosts
version=1.0
versionCode=1
author=local
description=Systemless ad-blocking hosts (StevenBlack unified)
EOF

echo "== tuning module =="
mkdir -p /data/adb/modules/tuning
cat > /data/adb/modules/tuning/module.prop <<'EOF'
id=tuning
name=Kernel Tuning
version=1.0
versionCode=1
author=local
description=IO scheduler + VM tuning
EOF
cat > /data/adb/modules/tuning/service.sh <<'EOF'
#!/system/bin/sh
# wait for boot
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 2; done
# storage IO
echo noop > /sys/block/mmcblk0/queue/scheduler
echo 512 > /sys/block/mmcblk0/queue/read_ahead_kb
echo 128 > /sys/block/mmcblk0/queue/nr_requests
# VM / zram friendly
echo 100 > /proc/sys/vm/swappiness
echo 100 > /proc/sys/vm/vfs_cache_pressure
echo 0 > /proc/sys/vm/page-cluster
# keep interactive governor responsive
for p in policy0 policy6; do
  d=/sys/devices/system/cpu/cpufreq/$p/interactive
  [ -d "$d" ] && echo 80 > $d/go_hispeed_load
  [ -d "$d" ] && echo 20000 > $d/timer_rate
done
EOF
chmod 755 /data/adb/modules/tuning/service.sh
chmod 644 /data/adb/modules/hosts_adblock/system/etc/hosts
chown -R 0:0 /data/adb/modules/hosts_adblock /data/adb/modules/tuning
echo "== modules now =="
ls /data/adb/modules

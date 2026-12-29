# Galaxy M10s (SM-M107F) — unlock, Magisk root, permanent debloat & tuning

A **real, tested, single-device case study** on a Samsung Galaxy M10s (SM-M107F, India `INS`, Android 11, build `M107FXXS5CWI1`, binary 5).

There is **no TWRP, no LineageOS and no maintained custom ROM** for this phone — the XDA threads are unanswered since 2021. This repo documents what *does* work: bootloader unlock → Magisk root (in recovery mode) → permanent removal of ~120 system APKs → tuning → a small "Root Mode" status widget.

> ⚠️ **Read first**
> - Tested on **my** SM-M107F (`INS`, `M107FXXS5CWI1`, Android 11) only. Don't run it blind on another model/binary.
> - Unlocking **wipes the phone** and **trips Knox forever** (warranty bit 1: Samsung Pay/Pass, Secure Folder, Find My Mobile, some banking apps stop working). No way back.
> - Everything here is at your own risk. I soft-bricked mine twice on the way (both times recovered — see Troubleshooting).

---

## What you end up with

| | Before | After |
|---|---|---|
| Installed packages | 392 | **272** |
| Movable RAM (idle) | ~870 MB | **1.0–1.4 GB** |
| Swap in use | 1.17 GB | **~60 MB** (idle, Magisk boot) |
| Google Maps | stock 10.62.1 — *"Update Maps to continue"* (blocked) | **26.49.01 working** |
| Google Play services | 21.15.15 (2021) — network location dead | **26.49.65** — location works |
| Root | — | **Magisk 31.1** (+ Zygisk, LSPosed 2.2.3, Firefds Kit R) |
| Ad-block | — | hosts module (~85k entries) |
| Boot | — | stock unrooted; **Vol Up + Power = rooted** (Magisk-in-recovery) |
| Extras | — | "Root Mode" widget + app (17 KB, source in `custom/rootmode`) |

---

## The one rule you must remember

This phone has **no ramdisk in the boot image**, so Magisk lives in the **recovery path** (Magisk's official "Samsung, Ramdisk: No" flow):

- **Normal power-on / reboot** → phone works, **root OFF**, modules OFF.
- **Hold VOL UP + POWER, release both at the SAMSUNG logo** → **root ON** (Magisk + all modules).
- While booted in root mode, `adb reboot recovery` also comes back **rooted** (handy: no buttons needed when ADB is authorised).
- `recovery` key combo + **long-press** VOL UP → actual stock recovery menu.

The included **Root Mode** widget shows which state you're in (green `ROOT: ON` / red `ROOT: OFF`) and the app has a one-tap **Reboot to ROOT mode** button (works while root is on).

---

## Prerequisites (macOS / Linux; Windows use Odin instead of samloader-rs)

- `adb` (Android platform-tools)
- [`samloader-rs`](https://github.com/topjohnwu/samloader-rs) — downloads firmware from Samsung and flashes in Download mode (Odin protocol) on macOS/Linux. Release used: **v3.0.0**
- [Magisk app **v31.1**](https://github.com/topjohnwu/Magisk/releases) (`Magisk-v31.1.apk`)
- The exact stock firmware for your model/region — you'll need the **AP tar** (~4.8 GB here) and the **BL / CP / CSC** tars.
- Always: **≥50 % battery**, a **data** USB cable straight to the computer, and `adb` authorised.

```bash
# 1. download the exact firmware that is installed on the phone
./samloader check-update -m SM-M107F -r INS -a
./samloader download -m SM-M107F -r INS -d firmware/M107FXXS5CWI1
./samloader verify-md5 firmware/M107FXXS5CWI1/*.tar.md5
```
(Current latest for `SM-M107F`/`INS` is `M107FXXS5CWI1/M107FODM5CVJ1/M107FDDS5CWI1/M107FXXS5CWI1` — also keep `BL`, `CP`, `CSC`.)

---

## Step 1 — Unlock the bootloader

1. Settings → About phone → Software information → tap **Build number** 7×.
2. Developer options → **USB debugging ON**, **OEM unlocking ON** (needs internet; wait a minute if the toggle is greyed).
3. Power the phone **off**, unplug the cable.
4. Hold **VOL UP + VOL DOWN** together and plug the USB cable into the computer. Keep holding ~2–3 s until the **Warning screen** (blue screen, yellow triangle) appears. Release.
5. **Press and HOLD VOL UP for ~7 seconds** — the screen changes to **"Device unlock mode"**.
   *(A short tap goes to ordinary Download mode instead — not what you want here.)*
6. Press **VOL UP once** to confirm ("Unlock bootloader"). The phone wipes and reboots (shows the "bootloader unlocked / integrity cannot be verified" warning → press **Power**).
7. On the Welcome screen: connect **Wi-Fi**, **skip** everything (no Samsung/Google account, no restore) and **set no PIN/pattern/lock** — a lock blocks ADB.
8. Enable Developer options again → **USB debugging ON** → plug in → **Always allow**. Verify:
   ```bash
   adb shell getprop ro.boot.vbmeta.device_state   # unlocked
   adb shell getprop ro.boot.warranty_bit          # still 0 here (trips after flashing Magisk)
   ```

---

## Step 2 — Magisk root (Recovery-mode patch)

Magisk's official Samsung flow, done from the terminal. **The phone is wiped again** at the end.

```bash
# 1. install Magisk app, push the AP tar
adb install Magisk-v31.1.apk
adb push firmware/M107FXXS5CWI1/AP_*.tar.md5 /sdcard/AP.tar.md5     # ~4.8 GB, 2-3 min

# 2. On the phone (or via adb input): Magisk → Install →
#    [x] Recovery mode   <- because "Ramdisk: No"
#    Patch firmware / image → Select from storage → AP.tar.md5
#    ... 2–5 minutes. If it crawls at ~0.4 MB/s, disable Play Store background work:
adb shell 'pm disable-user --user 0 com.android.vending; am force-stop com.android.vending'
#    Output: /sdcard/Download/magisk_patched-31100_XXXX.tar (3.28 GB; userdata.img.lz4 skipped)

# 3. pull it back and reboot to Download mode
adb pull /sdcard/Download/magisk_patched-31100_XXXX.tar patched/
adb reboot download      # then press POWER once if the orange warning shows

# 4. flash BL + patched AP + CP + CSC (CSC, not HOME_CSC — we want the wipe)
samloader flash --force \
  -b BL_*.tar.md5 \
  -a patched/magisk_patched-31100_XXXX.tar \
  -c CP_*.tar.md5 \
  -s CSC_OMC_ODM_*.tar.md5
```

5. The phone reboots → likely lands in the **red "not running Samsung's official software" loop**. Don't panic:
   the bootloader falls back to **Android recovery** ("Can't load Android system / data may be corrupted") → choose **Factory data reset** → confirm.
6. Phone boots to the Welcome screen → skip setup again, **no PIN**, connect Wi-Fi, enable Developer options + USB debugging, allow ADB.
7. Boot into root: **power off → hold VOL UP + POWER → release at the SAMSUNG logo**. Verify:
   ```bash
   adb shell 'ls -la /debug_ramdisk/su'            # -> ./magisk  (Magisk is running)
   adb shell '/debug_ramdisk/magisk -v'            # 31.1:MAGISK:R
   ```
8. Install the Magisk app again → it shows **31.1 installed** and asks *"Requires additional setup"* → **OK** (it reboots). After that, grant **Shell** root in Magisk → Superuser (or add a policy row: `magisk --sqlite "INSERT OR REPLACE INTO policies (uid, policy, until, logging, notification) VALUES(2000, 2, 0, 1, 1)"`).
9. If Magisk asks for "additional setup" again after a plain reboot, just boot with VOL UP + POWER.

> **Why the red loop?** Magisk-in-recovery needs a clean data wipe *after* the flash; the CSC flash + a recovery "Factory data reset" satisfies it. Booting normally afterwards works; only Magisk remains recovery-mode.

---

## Step 3 — Fix what the wipe broke (important!)

After every factory reset the phone reverts to 2023-era stock components:

| Problem after wipe | Cause | Fix (sideload APK, no Play Store needed) |
|---|---|---|
| Maps shows **"Update Google Maps to continue"** (stock 10.62.1) | Old version blocked by Google | Install **Google Maps 26.49.01** (arm64/universal nodpi, APK, Android 10+) |
| **Location stuck / wrong / no blue dot** indoors | Play Services reverted to `21.15.15` (2021) — network location provider dead | Install **Google Play services 26.49.65** (150400, arm64-v8a+armeabi-v7a, Android 11+, nodpi) |
| Zoomed map tiles stay blank | **Private DNS ad-block (`dns.adguard.com`) breaks map tile loading** | Set Private DNS → Off (use hosts-based ad-block instead) |

How these APKs were fetched without the Play Store: **APKMirror via a real Chrome window** (Playwright/CDP, port 9222) — `scripts/apkmirror_get.py` automates picking the right variant. Sites that block bots (APKPure, APKCombo) or hide links behind Cloudflare Turnstile (Uptodown) are not used.

F-Droid works fine for open-source apps: `https://f-droid.org/repo/<package>_<versionCode>.apk`.

---

## Step 4 — Debloat & permanent purge

All lists are in `scripts/`. Every removal was verified on-device.

| Phase | How | What |
|---|---|---|
| 1 (`phase1-list.txt`, 40 pkgs) | `pm uninstall -k --user 0` — **reversible**, no root | Facebook (4), Netflix (2), Opera Max, OneDrive, Meet, Feedback, Bixby settings, Pay mini, S Cloud, Theme Store, stickers, Dynamic lock, Reminder, Game Launcher/Tools, Discover, Watch/Mate stubs, Smart Switch, EasyMover, Aware, Beacon, Private Share, Galaxy Finder, My Galaxy, Diotek, Aura OOBE, Hiya, Story service, GPU watch, telemetry (DQ agent, DiagMon, Knox analytics, Security log) |
| 2 (`phase2-perf-list.txt`, 11) | same | Google app (`googlequicksearchbox`), **Play Store** (`vending`), YouTube, Android Auto, Samsung Account app (`osp.app.signin`), Find My Mobile, Game Optimizing Service (`gos`), Digital Wellbeing, Galaxy Store + push, Store widget |
| 3 (`phase3-perf-list.txt`, 11) | same | Galaxy Watch Manager (`waterplugin`), Samsung Core Services (`scs`), Mobile Service, Quick Share, Gmail, Edge panels (5 pkgs) |
| 4 (`phase4-purge-extra.txt`, 49) | **root: delete APK dirs from `/system` + `/product`** — permanent | factory/test/diag apps, casting/sharing plumbing (Smart View, AllShare, MDX, MCF, MFi), Knox stack (Secure Folder, KLMS, attestation, container, push, MDM), `com.google.android.gms.location.history`, Bixby `rubin`, Device Security, SmartFace |

```bash
# reversible phases (no root): for each list
./scripts/remove.sh            # phase 1 (phase-1 list is hardcoded in remove.sh)
./scripts/remove-phase.sh phase2-perf-list.txt removed-phase2.txt
./scripts/remove-phase.sh phase3-perf-list.txt removed-phase3.txt
# undo everything
./scripts/restore-all.sh

# permanent purge — needs ROOT active; generates scripts/purge-device.sh with dir paths
# (see docs/REPORT.md §13; run it with: su -c "sh /data/local/tmp/purge.sh")
```

**Notes**
- `pm uninstall --user 0` is undone by a factory reset; phase-4 file deletion is **not** (only a firmware reflash brings those back).
- After the purge: 110 APK dirs deleted, 0 failures, phone booted in ~60 s, core apps verified (launcher, dialer, messages, camera, gallery, settings, GMS, Maps, keyboard, clock, My Files, contacts, weather).
- **Keep** `com.google.android.gms`, `com.google.android.tts`, Samsung launcher/IME/Settings — Maps voice & UI depend on them.
- Play Store, Google app, YouTube, Gmail, Galaxy Store, etc. are **gone for good** after phase 4 unless you reflash firmware.

---

## Step 5 — Performance tuning

Re-applied after each wipe, persisted via `scripts/tuning-apply.sh` / undone via `scripts/tuning-reset.sh`:

```bash
wm size 540x1170 ; wm density 210            # render at 75% res, same layout scale
settings put global window_animation_scale 0.5
settings put global transition_animation_scale 0.5
settings put global animator_duration_scale 0.5
settings put secure wifi_scan_always_enabled 1   # MUST stay 1 — needed for network location!
settings put secure bluetooth_scan_always_enabled 1
svc power stayon usb
```

**Magisk modules installed from root** (all applied only in the ROOT boot):
- **LSPosed 2.2.3** (Zygisk) + **Firefds Kit [R] 11.0.1.2 beta 2** (One UI customisation; *activate it in the LSPosed manager*)
- ⚠️ **Do NOT install Universal GMS Doze 1.9.2 on this device.** It was the cause of the "map shows only roads on beige, spinner forever, Maps burning 70–100 % CPU" bug. Found by disabling all modules (map OK) and re-enabling one at a time: Zygisk/LSPosed alone = OK, **+ GMS Doze = map broken**, GMS Doze removed = zoomed maps load fine again. It is not in this setup.
- `hosts_adblock` — systemless hosts file (StevenBlack, ~85k entries) → ad-block without VPN/DNS
- `tuning` — `service.sh`: `noop` IO scheduler, read-ahead, `swappiness=100`, `vfs_cache_pressure=100`, interactive governor `go_hispeed_load=80`

Enable Zygisk: `magisk --sqlite "REPLACE INTO settings (key,value) VALUES('zygisk',1)"` then reboot to root.

Measured on Maps 26.49 / 540p / purged system: cold start **1.4–2.1 s** (was 3.7 s), panning frames 50th/90th/95th = 11/53/89 ms (was 23/61/73 ms at 720p before purge — GPU-bound on the Exynos 7884B, ~29 % janky frames vs 70 %). It's still a 2019 chip; **maps is the limit now, not RAM**.

---

## Step 6 — "Root Mode" widget + app (`custom/rootmode`)

A tiny Android app (17 KB APK, no Gradle) that answers *"am I rooted right now?"*:

- Home-screen **widget**: green `ROOT: ON — Magisk + modules active` / red `ROOT: OFF — Normal boot` (updates on boot & when opened)
- App screen: status, Magisk version, module list, **REBOOT TO ROOT MODE** button (runs `su -c reboot recovery`), **NORMAL REBOOT** button
- Build: `cd custom/rootmode && ./build.sh` (uses `aapt2`, `javac`, `d8`, `zipalign`, `apksigner` from Android SDK build-tools 35; keeps its own keystore)
- Magisk superuser: grant once (or insert the policy via `magisk --sqlite` as shown above)

| | |
|---|---|
| ![](screenshots/widget-root-on.png) | ![](screenshots/widget-root-off.png) |
| ![](screenshots/root-mode-app.png) | ![](screenshots/maps-2649.png) |

---

## Troubleshooting / gotchas (all hit in real life)

| Symptom | Cause | Fix |
|---|---|---|
| Holding Vol Up + Vol Down + plug does nothing | Phone was not powered **OFF**; or pressing from Android | Power off fully first; unplug; hold both; then plug |
| Lands in "Downloading…" instead of unlocking | Short-tapped Volume Up on the Warning screen | Reboot; at the Warning screen **long-press** Vol Up 7 s |
| Black screen / nothing after Download mode | Battery drained (screen-on download mode drains faster than USB charges) | Plug in, wait, hold Power 15–20 s |
| Red "not running Samsung's official software" loop after flashing patched AP | Magisk-in-recovery needs a data reset | Enter recovery (fallback) → **Factory data reset** |
| After `adb reboot` root is gone | Magisk lives in recovery path | Boot with VOL UP + POWER (or `adb reboot recovery` while ADB works) |
| `su` not found in adb shell during root boot | `su` is not in PATH | Use `/debug_ramdisk/su`; for apps, Magisk grants via its prompt |
| Old app su request denied silently | Prompt timed out | Insert policy: `magisk --sqlite "INSERT OR REPLACE INTO policies (uid, policy, until, logging, notification) VALUES(<uid>, 2, 0, 1, 1)"` |
| Maps says "Update Google Maps to continue" | Stock 10.62.1 blocked | Sideload 26.49.01 (step 3) |
| Location stuck in the sea / no blue dot | Play Services reverted to 21.15.15 → network location dead | Sideload 26.49.65 (step 3) |
| Map tiles blank when zooming (only road lines on beige, spinner, Maps ~70–100 % CPU) | **Universal GMS Doze 1.9.2** Magisk module (also: AdGuard Private DNS can contribute) | Disable/remove the GMS Doze module (touch `/data/adb/modules/universal-gms-doze/disable`, reboot) and set Private DNS → Off. Verified: zoomed maps render fully afterwards |
| Map tiles load after a fresh sideload but slowly | Sideloaded Maps/GMS never got AOT-compiled (Play Store does it) | `su -c "cmd package compile -m speed -f com.google.android.apps.maps"` |
| Phone sluggish right after every reboot | GMS/Maps recompile (load avg ~20 for 2–3 min) | Wait; don't judge performance in the first 3 min |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` on rebuilding Root Mode | New debug keystore each build | Keystore is now kept outside `build/` |
| Magisk app install progress ~0.4 MB/s | Play Store background work | `pm disable-user --user 0 com.android.vending` |

---

## Repo layout

```
README.md
docs/REPORT.md              # full device report, logs & step record
scripts/                    # debloat lists + remove/restore/purge, tuning, setup_root, apkmirror_get
custom/rootmode/            # Root Mode widget app source + build.sh
screenshots/
```

## Credits / sources

- [topjohnwu/Magisk](https://github.com/topjohnwu/Magisk) & [topjohnwu/samloader-rs](https://github.com/topjohnwu/samloader-rs) (GPL-3.0)
- [LSPosed](https://github.com/LSPosed/LSPosed) (GPL-3.0), [Firefds Kit](https://github.com/Firefds/FirefdsKit)
- [Universal GMS Doze](https://github.com/gloeyisk/universal-gms-doze) (GPL-3.0)
- [StevenBlack/hosts](https://github.com/StevenBlack/hosts) (MIT)
- APKs sideloaded from APKMirror; F-Droid for OSS apps
- Guides that helped: Magisk docs "Samsung Devices", The Custom Droid Samsung unlock guide, XDA M10s threads (2019–2021)

## License

MIT — do what you want, no warranty. Not affiliated with Samsung or Google.

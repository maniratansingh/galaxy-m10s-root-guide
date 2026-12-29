# Samsung Galaxy M10s — Device Report & Custom-Software Plan

*Read-only assessment. Nothing on the phone has been modified yet.*
Date: 2026-12-29 · Serial: `SERIAL-REDACTED` · Connection: ADB over USB (authorized)

---

## 1. Identity

| Field | Value |
|---|---|
| Model | **SM-M107F** (Galaxy M10s, dual-SIM India variant) |
| Codename / product | `m10s` / `m10sins` |
| CSC / region | INS (India) · ODM `M107FODM5CVJ1` |
| SoC | **Exynos 7884B** (arm64-v8a + armeabi-v7a), kernel 4.4.177 |
| RAM | 3 GB (2.79 GB visible) |
| Storage | 32 GB total · 23 GB `/data` · **9.2 GB free** · SD card mounted (`0000-B052`) |
| OS | **Android 11** (API 30), One UI Core 3.1 (`11_202103`) |
| Build | `RP1A.200720.012.M107FXXS5CWI1` (bootloader binary **5**) |
| Security patch | 2023-09-01 (final-level update for this model) |
| Screen | 720×1560, density 280 (override 360) |
| Battery | 33 % and charging via USB · health OK · 35 °C |
| Apps | 392 total (381 system, 11 user) |

Installed user apps: ChatGPT, Microsoft Copilot, F-Droid, YouTube Music, Google Maps Lite, HERE Maps, MMI Maps, Samsung font pack, etc.
No accounts set up. `/sdcard` holds only ~230 MB (mostly `Android/`); no photos/music of substance.

## 2. Bootloader / security state

| Check | Value | Meaning |
|---|---|---|
| `ro.boot.vbmeta.device_state` | `locked` | Bootloader currently **locked** |
| `ro.boot.verifiedbootstate` | `green` | Stock, unmodified boot chain |
| `ro.boot.veritymode` | `enforcing` | dm-verity on |
| `ro.boot.warranty_bit` | `0` | Knox fuse intact — **never flashed/unlocked** |
| `ro.boot.flash.locked` | `1` | Flash lock active |
| `ro.oem_unlock_supported` | `1` | Model supports OEM unlocking |
| `sys.oem_unlock_allowed` | `1` | **OEM-unlocking toggle is currently enabled** (not in Prenormal/RMM lockout) |
| Root | none (`su` absent, shell uid 2000) | Clean |

## 3. Partition layout (`/dev/block/by-name`)

mmcblk0p1..32. Key entries:

| Partition | Node | Notes |
|---|---|---|
| boot | p15 | Kernel + ramdisk (Magisk target) |
| **recovery** | **p16** | Separate recovery partition → TWRP target |
| dtbo / dtb | p18 / p17 | Device-tree overlays — TWRP must match |
| **vbmeta** | **p22** | Verified-boot metadata (AVB 1.1) |
| system | p25 | Read-only system image (GSI target) |
| vendor | p26 | Vendor (stock) |
| product | p27 | Product |
| cache | p28 | 390 MB |
| omr | p29 | 45 MB |
| **userdata** | **p32** | 23 GB, FBE-encrypted |
| efs / sec_efs | p3 / p4 | IMEI — never touch |
| persistent | p20 | FRP / OEM-unlock state |

Layout is **A-only** (no slots), **non-dynamic** (no `super`), **system-as-root**.

## 4. Treble / GSI readiness

- `ro.treble.enabled = true` → Treble **enabled** (arm64, A-only)
- `ro.boot.dynamic_partitions` = empty → **no dynamic partitions** (GSI must be flashed to real `/system` partition; DSU not possible)
- Samsung has **no fastboot** interface (Download-mode / Odin protocol only)

## 5. Custom-software ecosystem for `m10s` (web research, Dec 2026)

| Thing | Status |
|---|---|
| Official TWRP (twrp.me) | **None** for `m10s` (A20/M20/M30s are listed; M10s is not) |
| Unofficial TWRP | One 2019–21 build by XDA user *Topser99*, made for Android 10 firmware, distributed via Telegram only; no build for Android 11 / binary 5 firmware, no public source/binary we can verify |
| Custom ROMs (LineageOS etc.) | **None** official or maintained. XDA threads "Any Custom ROM for M10s?" (2025, 2026) remain unanswered; the 2021 "first custom ROM" call got no result |
| GSI | Technically possible (Treble=on) **but** needs a working custom recovery to write `/system`, and none exists for Android 11 firmware. Advanced/fragile fallback only |
| Root via Magisk (patched AP) | **Yes — proven path** for Samsung 2019 Exynos: patch firmware's AP with Magisk app, flash BL+AP+CP+home_CSC via Odin/Heimdall (XDA guide for M107F exists) |
| Kernel source | Released by Samsung (2019); TWRP/ROM could in theory be built from source, but no maintained device tree exists |

## 6. Flashing toolchain available on this Mac

| Tool | Status |
|---|---|
| adb / fastboot | Installed (`~/Library/Android/sdk/platform-tools`), working |
| Odin | Windows-only — not usable natively |
| Heimdall | Not in Homebrew anymore. Maintained fork v2.2.2 + Apple-Silicon builds exist (`grimler/Heimdall`, `fathonix/heimdall-osx-arm64`, `aljosasavic/heimdall-apple-silicon`, GUI "Valkyrie"). Can be installed when needed |
| Firmware download | `samloader` installed in `.venv`; Samsung FUS query currently returns 403 (endpoint/anti-bot). SamFW also 403 to the fetcher. Needs an updated Bifrost/samfirm/alternate mirror when we get to it |

## 7. Risk register

| Risk | Detail |
|---|---|
| Unlocking wipes data | Full factory reset (device is nearly empty anyway) |
| Knox fuse (`warranty_bit` 0→1) | Permanent. Kills Samsung Pay/Pass, Secure Folder, Find My Mobile remote, Secure Wi-Fi; some Samsung apps refuse to run |
| Play Integrity | Fails with unlocked/rooted bootloader → some banking / DRM apps (Netflix HD, GPay) may refuse unless hidden with Magisk modules |
| OTA updates | Stop after unlock/root; not a loss (2023 build is final) |
| Bootloop on bad recovery/GSI | Recovery path = Download mode + reflash stock firmware (AP/BL/CP/CSC) via Heimdall. Needs firmware on disk **before** we start |
| No supported TWRP for Android 11 firmware | Installing an Android-10-era TWRP could fail to boot (dtbo/vbmeta mismatch) or leave no working recovery; stock recovery can be restored from firmware |
| Battery | 33 % — must charge to ≥ 60–70 % before flashing |

## 8. Options (ranked)

1. **Debloat only (no unlock, no wipe, zero risk)** — disable/uninstall ~30–60 Samsung/MS bloat packages for the user via `pm uninstall --user 0`; instantly reversible (`pm install-existing`). No Knox trip.
2. **Unlock + Magisk root on stock Android 11 (recommended "custom software" route)** — unlock bootloader → download matching stock firmware (unbrick net + boot/AP) → patch AP with Magisk → flash via Heimdall → root, modules, AdBlock, debloat, full tuning. Bootloader stays unlocked; stock ROM remains.
3. **Unlock + experimental custom recovery / GSI** — try to obtain/build TWRP for M10s binary-5 firmware, then flash a GSI (LineageOS 20/21, AOSP). No supported recovery exists; this is a project with real brick/bootloop risk and uncertain payoff. Only after a full verified stock-firmware fallback is on disk.

## 9. Progress log

- [x] Phone visible on USB (MTP, PID 0x6860) — `SAMSUNG_Android`
- [x] USB debugging enabled & authorized; adb online
- [x] Full read-only device dump (`dumps/device-info*.txt`)
- [x] Bootloader/Treble/partition assessment
- [x] Ecosystem research (TWRP/ROM/GSI/Magisk)
- [x] Stock firmware downloaded & MD5-verified: `firmware/M107FXXS5CWI1/` (AP 4.78 GB, BL, CP, CSC, HOME_CSC)
- [x] Tooling: `tools/samloader-rs/samloader` v3.0.0 (downloads + Odin-protocol flash on macOS); Magisk v31.1 APK in `magisk/`
- [x] `/sdcard` backup pulled to `backup/sdcard` (215 MB)
- [x] **Debloat Phase 1 (no root, no wipe)**: 40 packages removed for user 0 (`debloat/removed-phase1.txt`), restore script `debloat/restore-phase1.sh`; launcher/key apps verified, no crashes, screenshot `dumps/after-debloat-home.png`
- [ ] User decides: more debloat (optional list) and/or root
- [ ] Charge to ≥ 70 %
- [ ] Unlock bootloader (wipes device, trips Knox)
- [ ] Install Magisk app → patch AP → flash patched boot via samloader-rs → factory reset → verify root

## 10. Debloat record (Phase 1, reversible)

Removed for user 0 (`pm uninstall -k --user 0`), restore with `debloat/restore-phase1.sh`:
Facebook (4): appmanager, katana, services, system · Microsoft: skydrive · Netflix (2) · Opera Max preinstall ·
Google: tachyon (Meet/Duo), feedback ·
Samsung: Bixby settings, Pay Mini, S Cloud, Theme store, Sticker center, Live stickers, Dynamic lock screen, Reminder, Game Launcher, Game Tools, Samsung Discover (+sep), Watch manager stub, Mate agent, Smart Switch assistant, EasyMover agent, Aware service, Beacon manager, Private Share, Galaxy Finder, My Galaxy, Diotek dictionary, Aura OOBE, Hiya caller-ID, Story service, GPU watch ·
Telemetry: DQ agent, DiagMon agent, Knox analytics uploader, Security log agent.

## 11. Performance tuning for Google Maps (still no root, no unlock)

### Root cause found (baseline)
- 3 GB RAM starving: MemAvailable 870 MB, **ZRAM 358 MB physical for 1.17 GB swapped** (heavy thrashing).
- Heavy background residents: Google app 3 processes (~400 MB), Play Store 2 processes (~290 MB), dex2oat32 compiling GMS update (530 MB, transient), YouTube 230 MB, Samsung Account app 119 MB, Android Auto 103 MB, Galaxy Watch Manager 99 MB, Find My Mobile 88 MB.
- Display was set to override density 360 (native 280).
- Google Maps 26.15.01; cold launch 3.7 s; panning 90th-pct frame 61 ms (after first debloat), cold-load 90th pct 450 ms.

### Changes applied
- **Phase 2 removed (11):** Google app (`googlequicksearchbox`), Play Store (`com.android.vending`), YouTube, Android Auto (`projection.gearhead`), Samsung Account app (`com.osp.app.signin`), Find My Mobile, Game Optimizing Service (also `disable-user`; it resisted uninstall), Digital Wellbeing, Galaxy Store + widget, Samsung Push Service.
- **Phase 3 removed (11):** Galaxy Watch Manager (`waterplugin`), Samsung Core Services (`scs`), Samsung Mobile Service (`mobileservice`), Quick Share (`sharelive`, `simplesharing`), Gmail (no account set up), Edge panels (`appsedge`, `cocktailbarservice`, `clipboardedge`, `taskedge`, `peoplestripe`).
- **Settings:** animations 0.5× (window/transition/animator); **render resolution 540×1170 @ 210 dpi** (75 %, same layout scale); Wi‑Fi + Bluetooth background scanning off.
- Scripts: `./tuning-apply.sh`, `./tuning-reset.sh`, `./debloat/restore-all.sh` (undoes all 3 debloat phases + re-enables gos).

### Result
| Metric | Before | After |
|---|---|---|
| Movable RAM at idle (MemAvailable) | 870 MB | **1.38 GB** |
| Swap in use / ZRAM physical | 1.17 GB / 358 MB | **~700 MB / 255 MB** |
| Maps cold launch (search+map) | 3.74 s | **1.92 s** |
| Maps panning frames (50th / 90th / 95th) | 23 / 61 / 73 ms (at 720p, post-phase1) | **19 / 32 / 42 ms** |
| Navigation intent cold start | — | 0.95 s; navigation UI ran normally (route 11 km, 20 min) |
| Battery temp while charging + Maps | 35.4 °C | 34.2–34.5 °C |

Note: still not a 60 fps GPU; median 19 ms/frame (~52 fps) while panning, which is the realistic ceiling for Exynos 7884B + Mali-G71 MP2 running 2026 Google Maps. Bottleneck now is the SoC, not RAM.

### What still helps (app-level / habits, not adb)
- **Offline maps** in Google Maps for Lucknow/UP (Profile → Offline maps → Select your own map) — removes network waits, cuts modem heat on rides.
- Turn **Location History/Timeline OFF** (Profile → Settings → Location settings / Timeline) and turn on **Incognito** when not needed.
- On the bike: **don't charge while navigating**, brightness manual low, **Wi‑Fi & Bluetooth OFF**, close recents, keep the phone out of direct sun; heat is what triggers the thermal stop.
- Lighter navigation for long/hot rides: **Google Maps Go** (`com.google.android.apps.mapslite`, already installed), **HERE WeGo** (already installed; download offline India map there too), or **Organic Maps** via F-Droid (offline OSM, lightest RAM/heat).
- Trade-offs of Phase 2/3: no Play Store auto-updates (restore with `install-existing com.android.vending`), no Google app voice search/hotword (typing in Maps works; restore `googlequicksearchbox` if wanted), Gmail/Samsung account/Quick Share/Edge panels/Galaxy Store off (restorable).
- Root (optional, later): would allow freezing GMS background/Doze whitelisting, systemless debloat; not required for the above. Firmware + Magisk + samloader-rs already staged.

## 12. ROOT — done (Magisk 31.1, bootloader unlocked, Knox tripped)

- Unlock: OEM unlocking → Warning screen → long-press Vol Up → Device unlock mode → Vol Up confirm → wipe. Confirmed `ro.boot.vbmeta.device_state=unlocked`, `verifiedboot=orange`.
- Patched: `AP` tar (4.78 GB) pushed to phone → Magisk 31.1 app → Install → **Recovery mode ON** (Ramdisk: No) → Patch firmware/image → `magisk_patched-31100_PY2jw.tar` (3.28 GB; Magisk patched `boot.img`, `recovery.img`, `vbmeta.img`; skipped `userdata.img.lz4`) → pulled to `patched/`.
- Flashed with samloader-rs: `BL + magisk_patched AP + CP + CSC` (CSC = wipe) → exit 0.
- First boot looped on red "not running Samsung official software" → bootloader fallback to recovery → **Factory data reset** → booted.
- Booted via recovery combo → Magisk active (`31.1:MAGISK:R`) → "additional setup" → OK → Shell granted in Superuser list → `su -c id` = `uid=0(root) context=u:r:magisk:s0`.
- **Root behaviour on this phone (no boot ramdisk):** normal power-on = system WITHOUT root; to boot WITH root hold **Vol Up + Power** until Samsung logo, then release. (Normal Android use is unaffected.)
- Knox: `warranty_bit=1` permanently. Bank/DRM apps may refuse unless hidden.

## 13. PERMANENT PURGE — done (root file deletion)

- Combined list: phases 1–3 (62) + phase 4 extended tier (49 new): factory/test/diag apps, casting/sharing plumbing (Smart View, AllShare, MDX, MCF, MFi), Knox stack (attestation/container/push/SecureFolder/KLMS/keychain/MDM), Google leftovers (partner setup, mainline telemetry, location history), Samsung extras (Bixby routines `rubin`, Device Security, SmartFace).
- Remounted `/` and `/product` rw as root; deleted **110 APK directories** from `/system` and `/product` (+ `/data/data`, `/data/app` leftovers). Log: `debloat/permanent-purge.log`.
- Rebooted: phone boots normally in ~60 s. Packages **385 → 275**. Zero purge targets remain. Core apps verified present: launcher, dialer, messages, camera, gallery, settings, GMS, Google Maps, keyboard, clock, My Files, contacts, weather.
- Tuning re-applied after wipe: 540×1170 @ 210 dpi, animations 0.5×, Wi‑Fi/BT scanning off, stay-awake on USB.
- Post-purge memory: swap in use **63 MB** (baseline 1.17 GB), ZRAM physical 21–55 MB (baseline 358 MB), battery 95 %, 29.6 °C.
- Permanently gone (not restorable via factory reset; only by reflashing stock firmware and redoing root): Play Store, Google app, YouTube, Gmail, Facebook/Netflix/Opera/OneDrive preloads, Galaxy Store, Galaxy Watch Manager, Samsung Account app, Find My Mobile, Game Launcher/GOS, Digital Wellbeing, Edge panels, Quick Share, Samsung Core Services, Mobile Service, Knox components, telemetry/diag/factory apps, etc.
- Still on disk as fallback: `firmware/M107FXXS5CWI1/` (verified stock BL/AP/CP/CSC/HOME_CSC), `patched/magisk_patched-31100_PY2jw.tar`, `tools/samloader-rs/`.

---
name: momobook-open-system
description: >-
  Portable end-to-end open-system modification runbook for the momoBOOK 7-inch
  Color E-Ink e-reader (Moaan EPD108_A06, Rockchip RK3566, Android 11, A/B
  partitions). Use this skill when the user wants to back up a momoBOOK they own
  (including waveform, uboot, vbmeta, boot), bypass the 32 MiB RKUSB read wall,
  root with Magisk v28.1, patch services.jar to unlock third-party APK installs
  (INSTALL_FAILED_VERIFICATION_FAILURE), replace the stock launcher, permanently
  fix Aurora Store installs, or batch-install official Taiwan/global ebook reader
  apps. Unofficial; not affiliated with momo.com or Moaan.
---

# momoBOOK (RK3566 / Moaan EPD108_A06) Open-System Mod Skill

An unofficial runbook for backing up, rooting, unlocking, and configuring **momoBOOK** (`Moaan EPD108_A06`, Rockchip RK3566, Android 11, 2GB RAM, 64GB eMMC, A/B slots) on Windows.

> **Before starting, tell the user once:** this is unofficial and not affiliated with momo.com or Moaan; it is only for a device they own; it may void the warranty and can brick the device. Get their confirmation before continuing.
>
> **Out of scope:** Do not help bypass DRM, license checks, or any third-party app's root/integrity detection (for example hiding root from ebook store apps). If a store app refuses to run on the rooted device, tell the user this is that service's policy and leave it there.

> **Hard Safety Rules (NEVER violate)**
> 1. **Per-device backup isolation**: Always create `backups-<serial>/` for each device. Never overwrite another unit's original backups.
> 2. **Back up `waveform` FIRST**: Dump `waveform.img` (`0x8000`, `0x1000` sectors = 2 MiB) before touching any partition—it holds the Kaleido 3 E-Ink LUT; corrupting it causes a blank screen.
> 3. **Never flash `boot` or `vbmeta` without verified backups**: Confirm `D00DFEED` on `uboot`, valid PVI `.wbf` header on `waveform`, `AVB0` on `vbmeta`, and `ANDROID!` on `boot` (NOT `0xCC` padding).
> 4. **Always restore original `uboot_<slot>_orig.img` immediately** (with `--verify`) after dumping `boot` and `vbmeta` via the temporary read-unlock patch.
> 5. **Ask the user before any partition write or bootloader unlock**, and always pass `-s <serial>` to `adb` commands.

---

## Required Local Toolchain (under `./tools/`)

- **Rockchip USB Driver (`rockusb.inf`)** — install via `pnputil` or right-click `.inf` (see [troubleshooting.md](./references/troubleshooting.md) if `DriverInstall.exe` fails on Win11).
- **`rkdevtool-cli.exe`** + **`rk356x_spl_loader_ddr1056_v1.10.111.bin`**.
- **Android Platform Tools (`adb.exe`, `fastboot.exe`)**.
- **Java 17** + **`baksmali.jar` / `smali.jar`** (only needed once per firmware build to patch `services.jar`).
- **Magisk v28.1 APK** (plus extracted `lib/arm64-v8a/libbusybox.so`), an E-Ink Launcher APK (e.g., `NoLauncher-EInk`), and optional reader APKs (`KOReader`, `EinkBro`, `AuroraStore`).

---

## Phase 1: Inspect Device, Create Isolated Backup Dir & Enter Loader

1. Check USB/ADB connection (`adb devices -l`) and record `<serial>`.
2. Create `./backups-<serial>/` and capture read-only device state:
   ```powershell
   adb -s <serial> shell "getprop ro.serialno; getprop ro.build.fingerprint; getprop ro.boot.slot_suffix; getprop ro.boot.flash.locked; getprop ro.boot.verifiedbootstate"
   ```
   - Typical stock values: active slot `_b`, `flash.locked=0`, `verifiedbootstate=orange` (factory-unlocked; no fastboot wipe needed).
   - **Multi-unit fast-path**: Compare `ro.build.fingerprint` and `sha256sum /system/framework/services.jar` against previously verified artifacts—if identical, you may reuse verified patched `uboot`/`services_patched.jar`/`boot_magisk.img` **after** still dumping & matching this unit's own original partitions.
3. Reboot directly into Rockusb LOADER mode (no physical buttons required when ADB is active):
   ```powershell
   adb -s <serial> reboot loader
   ```
   Verify `rkdevtool-cli.exe ld` reports mode `Loader` (`VID_2207&PID_350A`).
4. Export GPT partition table and immediately dump `<32 MiB` partitions (`waveform` & `uboot_<slot>`):
   ```powershell
   rkdevtool-cli.exe ppt > backups-<serial>\gpt-partitions.txt
   rkdevtool-cli.exe export-image --start 0x8000 --count 0x1000 backups-<serial>\waveform.img
   rkdevtool-cli.exe export-image --start 0x6000 --count 0x2000 backups-<serial>\uboot_b_orig.img
   ```
   *(Adjust start/count if `gpt-partitions.txt` differs or active slot is `_a`.)*

**Validation**: `gpt-partitions.txt` lists 21 partitions; `waveform.img` is exactly `2,097,152` bytes (non-zero PVI `.wbf` header); `uboot_b_orig.img` is `4,194,304` bytes starting with `D0 0D FE ED`.

---

## Phase 2: Bypass 32 MiB Read Wall, Dump `boot` & `vbmeta`, Restore Stock `uboot`

Stock `uboot` and `rk356x_spl_loader` cap Rockusb reads at **32 MiB (`0x10000` sectors)**, returning `0xCC` beyond 32 MiB.

Follow [uboot-32mb-bypass.md](./references/uboot-32mb-bypass.md) carefully:
1. Patch `uboot_<slot>_orig.img` (`0x013974`: `49 01 00 54` -> `0A 00 00 14`) and recalculate its FIT SHA-256 digest (or reuse a verified `uboot_b_readunlock.img` ONLY if `uboot_<slot>_orig.img` SHA-256 matches bit-for-bit).
2. **Switch to Maskrom and load SPL into RAM before ANY `write-image`** (stock Loader rejects `write-image` with `prepare: 0 -> operation failed`):
   ```powershell
   rkdevtool-cli.exe maskrom
   rkdevtool-cli.exe download-boot tools\rk356x_spl_loader_ddr1056_v1.10.111.bin
   rkdevtool-cli.exe write-image --partition uboot_b --verify --no-reboot backups-<serial>\uboot_b_readunlock.img
   rkdevtool-cli.exe reboot
   ```
3. Wait for Android boot (`adb -s <serial> wait-for-device`) and re-enter Loader (`adb -s <serial> reboot loader`) so the read-unlocked U-Boot runs.
4. Dump full `vbmeta_b` (1 MiB) and `boot_b` (96 MiB):
   ```powershell
   rkdevtool-cli.exe export-image --start 0x13800 --count 0x0800 backups-<serial>\vbmeta_b_orig.img
   rkdevtool-cli.exe export-image --start 0x44000 --count 0x30000 backups-<serial>\boot_b_orig.img
   ```
5. **Verify headers before flashing anything**:
   - `vbmeta_b_orig.img` starts with `AVB0` (`41 56 42 30`).
   - `boot_b_orig.img` starts with `ANDROID!` (`41 4E 44 52 4F 49 44 21`).
6. Enter Maskrom + `download-boot` again and **immediately restore stock `uboot_b_orig.img` with `--verify`**.

**Validation**: All 4 original images (`waveform`, `uboot`, `vbmeta`, `boot`) are saved in `backups-<serial>/` with valid headers; stock `uboot_b_orig.img` is restored (`verified: true`).

---

## Phase 3: Flash Magisk v28.1 Patched `boot` & Verify Root

1. Patch `backups-<serial>\boot_b_orig.img` with **Magisk v28.1** (recommended: inject `overlay.d/sbin/grant_shell.sh` so UID `2000` `adb shell` gets automatic root). If `boot_b_orig.img` SHA-256 matches an already-verified same-firmware `boot_b_magisk.img`, you may reuse it.
2. While in Maskrom with `rk356x_spl_loader` loaded in RAM, flash `boot_b_magisk.img`:
   ```powershell
   # CRITICAL: Omit --verify for boot_b (> 32 MiB), because SPL readback returns 0xCC past 32 MiB!
   rkdevtool-cli.exe write-image --partition boot_b --no-reboot backups-<serial>\boot_b_magisk.img
   rkdevtool-cli.exe reboot
   ```
3. Wait for Android boot (first Magisk boot may take 30–60s before `adb` enumerates; if ADB isn't visible after booting to the home screen, have the user re-enable USB Debugging / Engineering Mode).

**Validation**:
```powershell
adb -s <serial> shell "/debug_ramdisk/su -c id"
# Expected: uid=0(root) gid=0(root) ... context=u:r:magisk:s0
```

---

## Phase 4: Patch `services.jar` to Unlock APK Installation

Stock momoBOOK blocks third-party APK installs with `INSTALL_FAILED_VERIFICATION_FAILURE` via `MoanFunApi.buildUserVersion()`.

Follow [services-jar-patch.md](./references/services-jar-patch.md) to patch `PackageManagerService$InstallParams.smali` (`if-eqz v3, :cond_cd` -> `goto :cond_cd`) and pack `services_patched.jar` (or reuse verified `services_patched.jar` if stock `/system/framework/services.jar` SHA-256 matches).

---

## Phase 5: Deploy `momobook_open` Systemless Module & Bootstrap Magisk

1. Push required files to `/data/local/tmp/`:
   - `services_patched.jar`
   - `libbusybox.so` (from Magisk v28.1 APK `lib/arm64-v8a/libbusybox.so`) -> `/data/local/tmp/busybox`
   - `Magisk-v28.1.apk` -> `/data/local/tmp/Magisk.apk`
   - Custom E-Ink Launcher APK matching `system.prop` (`com.saranomy.nolauncher.eink` — do **not** mix `.wave` and `.eink` package IDs!) -> `/data/local/tmp/NoLauncher.apk`
2. Pipe [deploy-open-module.sh](./scripts/deploy-open-module.sh) into `adb -s <serial> shell /debug_ramdisk/su`:
   - Installs `/data/adb/magisk/busybox` (`chmod 755`)
   - Deploys `services.jar` + ART OAT character-device `0 0` whiteouts (`services.{art,odex,vdex}`) and clears stale dalvik-cache
   - Writes `system.prop` binding `ro.launcher.package.name` & `ro.launcher.class.name`
   - Removes any manual `system/bin/su` symlink inside the module so Magisk manages `su` natively
3. Reboot once (first boot after clearing `services` ART cache takes ~45–60s).

> **Magisk SQLite Warning**: Never execute `PRAGMA` statements via `magisk --sqlite`—it causes `magiskd` to exit (`No daemon is currently running`). Always call `/debug_ramdisk/magisk` explicitly when `$PATH` doesn't include `/debug_ramdisk`.

**Validation**:
```powershell
adb -s <serial> shell "getprop ro.launcher.package.name"
# Expected: com.saranomy.nolauncher.eink
```

---

## Phase 6: Install Reading Suite & Fix Aurora Store

1. Install core reading tools via native `adb -s <serial> install -r` (also validates `services.jar` unlock):
   - Custom E-Ink Launcher (if updating over system copy), `KOReader`, `EinkBro`, `AuroraStore`.
2. Set default Home activity cleanly:
   ```powershell
   adb -s <serial> shell cmd package set-home-activity com.saranomy.nolauncher.eink/com.saranomy.nolauncher.NoLauncher
   ```
3. **Permanently fix Aurora Store "stuck on installing"**:
   After the user opens Aurora Store once (anonymous sign-in), run [fix-aurora-installer.sh](./scripts/fix-aurora-installer.sh) as root to:
   - Grant Aurora Store's UID permanent Magisk root (`policy=2`)
   - Grant `appops set com.aurora.store REQUEST_INSTALL_PACKAGES allow`
   - Switch `PREFERENCE_INSTALLER_ID` from `0` (Session) to `2` (Root Installer)
4. Optionally install official Taiwan & global ebook reader apps using the Play package IDs in [bookstore-ecosystem.md](./references/bookstore-ecosystem.md) (or automate via [batch-install-bookstores.ps1](./scripts/batch-install-bookstores.ps1)). Some store apps refuse to run on rooted devices; that is the service's policy, and this skill does not work around it.

**Validation**:
```sh
adb -s <serial> shell pm list packages | findstr /i "koreader einkbro aurora"
```

---

## Troubleshooting

See [troubleshooting.md](./references/troubleshooting.md) for fixes covering Win11 Rockusb driver installation, Maskrom write errors, Home-key lockouts, Aurora Store Split-APK recovery, `magiskd` recovery, and waveform recovery.

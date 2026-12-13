# momoBOOK Open-System Troubleshooting Guide

## 1. Windows 11 `DriverInstall.exe` Shows Blank Red-X Dialog
- **Symptom**: Rockchip `DriverAssitant` (`DriverInstall.exe`) fails with an empty red-X error popup on Windows 11.
- **Fix**: Bypass `DriverInstall.exe` and install the `.inf` directly:
  - Right-click `rockusb.inf` -> **Install**, or run `pnputil /add-driver <path>\rockusb.inf /install` in an elevated terminal.
  - Verify `Rockusb Device` (`VID_2207&PID_350A`) appears in Device Manager / `Get-PnpDevice`.

## 2. `rkdevtool-cli write-image` Fails Immediately With `prepare (...): 0 -> Device indicated operation failed`
- **Cause**: Stock U-Boot's LOADER mode rejects `write-image` preparation.
- **Fix**: Switch to Maskrom and download the RK3566 SPL loader into RAM first:
  ```powershell
  .\tools\rkdevtool-cli\rkdevtool-cli.exe maskrom
  .\tools\rkdevtool-cli\rkdevtool-cli.exe download-boot tools\rk356x_spl_loader_ddr1056_v1.10.111.bin
  ```

## 3. `write-image --partition boot_b --verify` Fails at LBA `278528` (`Readback verification failed`)
- **Cause**: `rk356x_spl_loader` enforces the 32 MiB read wall, returning `0xCC` during readback verification of `boot_b` (`0x44000` = 136 MiB).
- **Fix**: Omit `--verify` when flashing `boot_b` (only pass `--verify` for `< 32 MiB` partitions like `uboot_b` or `waveform`). If a failed partial write drops the board into LOADER mode on reboot, simply re-enter Maskrom, reload SPL, and write `boot_b` cleanly without `--verify`.

## 4. `magisk: inaccessible or not found` or `No daemon is currently running!`
- **Cause A**: On a fresh Magisk flash, `/debug_ramdisk` is not in default `$PATH`.
  - **Fix**: Always call `/debug_ramdisk/magisk` and `/debug_ramdisk/su` explicitly, and install `/data/adb/magisk/busybox` (`libbusybox.so`, `chmod 755`).
- **Cause B**: Executing SQLite `PRAGMA` statements via `magisk --sqlite` crashes `magiskd`.
  - **Fix**: Never run `PRAGMA` through `magisk --sqlite`. If `magiskd` exits, simply `adb -s <serial> reboot` to restore it cleanly.

## 5. Home Button / Gesture Always Returns to Stock momoBOOK Launcher (or Duplicate Launcher Appears)
- **Cause**: Stock firmware hard-binds Home via `ro.launcher.package.name` and `ro.launcher.class.name`, or the installed launcher package name (`com.saranomy.nolauncher.wave` vs `com.saranomy.nolauncher.eink`) does not match `system.prop`.
- **Fix**:
  1. Ensure `system.prop` inside `/data/adb/modules/momobook_open/system.prop` matches your exact installed launcher package & class.
  2. Remove any conflicting old launcher APK from `/data/adb/modules/momobook_open/system/app/NoLauncher/`.
  3. Run `cmd package set-home-activity <pkg>/<activity>` and reboot.

## 6. Aurora Store Says "管理員不允許安裝來路不明的app" or Hangs on "安裝中"
- **Cause**: Aurora Store defaults to `PREFERENCE_INSTALLER_ID=0` (Session Installer) without `REQUEST_INSTALL_PACKAGES`, causing Split APKs to hang.
- **Permanent Fix**: Run [fix-aurora-installer.sh](../scripts/fix-aurora-installer.sh) as root to grant Magisk Root (`policy=2`) + `REQUEST_INSTALL_PACKAGES allow` + switch `PREFERENCE_INSTALLER_ID` to `2` (Root Installer).
- **Manual Recovery** (if an app's split APKs are already cached in `/data/data/com.aurora.store/cache/Downloads/<pkg>/<ver>/`): install via `pm install-create -r -S <total>` -> `pm install-write` -> `pm install-commit`.

## 7. 博客來電子書 (`tw.com.books.android.ebook`) Refuses Login ("作業系統保護不當或被破解")
- **Fix**:
  1. Confirm `tw.com.books.android.ebook` is ALREADY installed, then run [enable-denylist.sh](../scripts/enable-denylist.sh) as root (enables Zygisk, enforces DenyList, adds `tw.com.books.android.ebook`, removes any manual `momobook_open/system/bin/su`).
  2. Reboot once if Zygisk was not previously enabled.
  3. Verify `/debug_ramdisk/magisk --denylist status` prints `Denylist is enforced` and `--denylist ls` lists `tw.com.books.android.ebook`.
  4. If an app still flags the Magisk Manager package itself, open Magisk Manager -> Settings -> **Hide the Magisk app (隱藏 Magisk 應用程式)**.

## 8. Blank E-Ink Screen After Accidental `waveform` Corruption
- **Fix**: Flash a verified 2 MiB `waveform.img` (`0x1000` sectors, valid PVI `.wbf` header) from the same hardware model (`Moaan EPD108_A06`, 7" Kaleido 3 1264×1680) back to LBA `0x8000` via Maskrom + SPL Loader (`write-image --partition waveform --verify waveform.img`), then restore `boot`.

## 9. `adb.exe` / `gradlew.bat` / `rkdevtool-cli.exe` Fails Inside Restricted Agent Sandboxes
- **Fix**: Run USB/loopback/Gradle-cache commands outside the restricted sandbox while keeping file processing and script generation sandboxed.

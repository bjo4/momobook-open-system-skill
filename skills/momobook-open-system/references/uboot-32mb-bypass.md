# RK3566 U-Boot 32 MiB Read-Limit Bypass & Safe Backup Procedure

## Problem Statement

On the momoBOOK (`Moaan EPD108_A06`, RK3566), both the stock `rk356x_spl_loader` and stock `uboot` enforce a **32 MiB (`0x10000` LBA sectors)** read cap over Rockusb (`export-image`). Attempting to dump `boot_b` (typically at LBA `0x00044000`, size `0x00030000` = 96 MiB) directly returns `0xCC`-filled dummy bytes instead of the real `ANDROID!` boot image.

---

## Step 1: Export GPT, `waveform.img` & Original `uboot_<slot>`

Always use a per-device directory `backups-<serial>/` and verify exact sector coordinates from `gpt-partitions.txt` (typical `_b` layout):

```powershell
.\tools\rkdevtool-cli\rkdevtool-cli.exe ppt > backups-<serial>\gpt-partitions.txt
.\tools\rkdevtool-cli\rkdevtool-cli.exe export-image --start 0x8000 --count 0x1000 backups-<serial>\waveform.img
.\tools\rkdevtool-cli\rkdevtool-cli.exe export-image --start 0x6000 --count 0x2000 backups-<serial>\uboot_b_orig.img
```

Verify headers before proceeding:
- `waveform.img` (2,097,152 bytes): valid non-zero PVI `.wbf` header (not all `0x00` or `0xCC`).
- `uboot_b_orig.img` (4,194,304 bytes): starts with `D0 0D FE ED` (big-endian FDT/FIT magic).

---

## Step 2: Patch the Single AArch64 Branch Instruction + FIT SHA-256

Inside the `uboot` binary payload inside `uboot_b_orig.img`:
- **Offset**: `0x013974` (verify original bytes match `49 01 00 54` before patching!)
- **Original bytes**: `49 01 00 54` (`b.ls #0x28` — conditional branch enforcing the 32 MiB cap)
- **Patched bytes**: `0A 00 00 14` (`b #0x28` — unconditional branch bypassing the cap)
- **FIT Integrity**: Recalculate the SHA-256 digest of the `uboot` node payload and update the corresponding `value` property in the FIT FDT structure so SPL verifies and boots the patched U-Boot cleanly.

> **Never skip the FIT SHA-256 update** — RK3566 SPL checks the FIT digest before jumping to U-Boot. If this device's `uboot_b_orig.img` SHA-256 matches an already-verified `uboot_b_readunlock.img` source, you may reuse that patched image directly.

---

## Step 3: Temporarily Flash Patched U-Boot & Dump Real Partitions

> **Critical `rkdevtool-cli` Rules**
> 1. Stock U-Boot's Loader mode rejects `write-image` preparation (`prepare: 0 -> Device indicated operation failed`). **Always switch to Maskrom and run `download-boot` with `rk356x_spl_loader_ddr1056_v1.10.111.bin` before ANY `write-image`!**
> 2. When writing partitions **below 32 MiB** (like `uboot_b` at `0x6000`), pass `--verify`.
> 3. When writing partitions **above 32 MiB** (like `boot_b` at `0x44000`), **OMIT `--verify`**—SPL's 32 MiB read wall causes readback verification to return `0xCC` and abort at LBA `278528`!

1. Switch to Maskrom, load SPL into RAM, write `uboot_b_readunlock.img`, and reboot:
   ```powershell
   .\tools\rkdevtool-cli\rkdevtool-cli.exe maskrom
   .\tools\rkdevtool-cli\rkdevtool-cli.exe download-boot tools\rk356x_spl_loader_ddr1056_v1.10.111.bin
   .\tools\rkdevtool-cli\rkdevtool-cli.exe write-image --partition uboot_b --verify --no-reboot backups-<serial>\uboot_b_readunlock.img
   .\tools\rkdevtool-cli\rkdevtool-cli.exe reboot
   ```
2. Wait for Android boot (`adb -s <serial> wait-for-device`) and re-enter Loader via `adb -s <serial> reboot loader` (now running the read-unlocked U-Boot).
3. Dump `vbmeta_b` (1 MiB) and `boot_b` (96 MiB):
   ```powershell
   .\tools\rkdevtool-cli\rkdevtool-cli.exe export-image --start 0x13800 --count 0x0800 backups-<serial>\vbmeta_b_orig.img
   .\tools\rkdevtool-cli\rkdevtool-cli.exe export-image --start 0x44000 --count 0x30000 backups-<serial>\boot_b_orig.img
   ```

---

## Step 4: Verify Dumps, Restore Original U-Boot & Flash Magisk `boot_b`

1. Verify magic headers:
   - `backups-<serial>\vbmeta_b_orig.img`: first 4 bytes MUST be `41 56 42 30` (`AVB0`).
   - `backups-<serial>\boot_b_orig.img`: first 8 bytes MUST be `41 4E 44 52 4F 49 44 21` (`ANDROID!`).
2. Enter Maskrom + load SPL, **immediately restore `uboot_b_orig.img` (`--verify`)**, then flash `boot_b_magisk.img` (**without `--verify`**) and reboot:
   ```powershell
   .\tools\rkdevtool-cli\rkdevtool-cli.exe maskrom
   .\tools\rkdevtool-cli\rkdevtool-cli.exe download-boot tools\rk356x_spl_loader_ddr1056_v1.10.111.bin
   .\tools\rkdevtool-cli\rkdevtool-cli.exe write-image --partition uboot_b --verify --no-reboot backups-<serial>\uboot_b_orig.img
   .\tools\rkdevtool-cli\rkdevtool-cli.exe write-image --partition boot_b --no-reboot backups-<serial>\boot_b_magisk.img
   .\tools\rkdevtool-cli\rkdevtool-cli.exe reboot
   ```

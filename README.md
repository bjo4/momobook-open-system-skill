# momoBOOK Open-System Agent Skill

[![Agent Skills Standard](https://img.shields.io/badge/Agent%20Skill-Open%20Standard-111111)](./skills/momobook-open-system/SKILL.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-00897B.svg)](./LICENSE)

An unofficial **AI Agent Skill** for backing up, rooting, unlocking, and converting the **momoBOOK 7-inch Color E-Ink e-reader** (`Moaan EPD108_A06`, Rockchip RK3566, Android 11, A/B partitions) into an open Android e-reader.

Tested by the author on a few physical devices, with backup checks and per-device backup isolation built in. No proprietary firmware or commercial APKs are included. **Not affiliated with momo.com or Moaan; see the [Disclaimer](#disclaimer) before use.**

---

## What This Skill Teaches Your AI Agent

1. **Per-Device Backup Isolation & `waveform` First** — Always creates `backups-<serial>/` and backs up the 2 MiB Kaleido 3 `waveform.img` (`0x8000`) and `uboot_<slot>` before touching any partition.
2. **RK3566 32 MiB Read-Wall Bypass** — Patches a single AArch64 branch instruction (`0x013974`) + FIT SHA-256 to dump full 96 MiB `boot` (`ANDROID!`) and 1 MiB `vbmeta` (`AVB0`), then immediately restores and verifies stock `uboot`.
3. **Maskrom + SPL Loader Flashing Rules** — Enforces `maskrom` -> `download-boot` before `write-image` and omits `--verify` for partitions above 32 MiB (`boot_b`) to prevent SPL readback aborts.
4. **Magisk v28.1 Root & `services.jar` APK Unlock** — Systemless `services.jar` patch (`MoanFunApi.buildUserVersion()`) + ART OAT `mknod c 0 0` whiteouts to remove `INSTALL_FAILED_VERIFICATION_FAILURE` cleanly.
5. **Custom E-Ink Launcher Binding** — Overrides `ro.launcher.package.name` / `ro.launcher.class.name` via Magisk `system.prop` so Home returns cleanly to your custom E-Ink launcher.
6. **Aurora Store Root Installer Fix & Reading Apps** — Fixes Aurora Store hangs (`PREFERENCE_INSTALLER_ID=2` + `REQUEST_INSTALL_PACKAGES`) and automates batch installation of official ebook reader apps from Google Play.

---

## Repository Structure

```text
.
├── README.md
├── LICENSE
└── skills/
    └── momobook-open-system/
        ├── SKILL.md                               # Main 6-phase runbook + Hard Safety Rules
        ├── README.md                              # Cross-agent install guide
        ├── references/
        │   ├── uboot-32mb-bypass.md               # 32 MiB read-wall bypass & Maskrom SPL flashing
        │   ├── services-jar-patch.md              # services.jar smali patch + ART OAT whiteouts
        │   ├── bookstore-ecosystem.md             # Taiwan/global ebook reader app Play IDs
        │   └── troubleshooting.md                 # Troubleshooting notes
        └── scripts/
            ├── deploy-open-module.sh              # Magisk Systemless module + BusyBox + system.prop
            ├── fix-aurora-installer.sh            # Permanent Aurora Store Root Installer fix
            └── batch-install-bookstores.ps1       # Automated Aurora Store batch installer
```

---

## Quick Install Into Any AI Coding Agent

### Option 1: Copy Into Your Agent's Skills Directory

Clone this repo and copy `skills/momobook-open-system/` into your agent's skill folder:

| AI Agent | Workspace Path | Global Path |
| :--- | :--- | :--- |
| **Antigravity** | `.agents/skills/momobook-open-system/` | `~/.gemini/config/skills/momobook-open-system/` |
| **Claude Code** | `.claude/skills/momobook-open-system/` | `~/.claude/skills/momobook-open-system/` |
| **OpenAI Codex** | `.agents/skills/momobook-open-system/` | `~/.codex/skills/momobook-open-system/` |
| **Cursor** | `.cursor/skills/momobook-open-system/` | `~/.cursor/skills/momobook-open-system/` |
| **Gemini CLI** | `.gemini/skills/momobook-open-system/` | `~/.gemini/skills/momobook-open-system/` |

### Option 2: `npx skills` CLI

```bash
npx skills add bjo4/momobook-open-system-skill
```

Once installed, simply prompt your agent: *"幫我改機 momoBOOK"* or *"Back up and unlock my momoBOOK"*.

---

## Disclaimer

- **Unofficial project.** This project is not affiliated with, endorsed by, or sponsored by momo.com Inc. (富邦媒體科技), Moaan, Rockchip, or any ebook store. "momoBOOK" and all other product names and trademarks belong to their respective owners and are used here only to describe device compatibility.
- **Your own device only.** Use these instructions only on a device you own. Modifying the bootloader, boot image, or system framework may void your warranty, and a mistake can leave the device unbootable ("bricked"). You proceed entirely at your own risk; the software is provided "AS IS" under the MIT License.
- **No proprietary files.** This repository contains documentation and automation scripts only. It does not include stock firmware images, vendor loaders, proprietary binaries, or third-party APKs. Always make and verify your own per-device backups (`waveform`, `uboot`, `vbmeta`, `boot`) before flashing.
- **No DRM or root-detection circumvention.** This project does not provide methods to bypass DRM, license checks, or the root/integrity detection of any third-party app or service. Some ebook or streaming apps may refuse to run on a rooted device; follow each service's terms of use.
- **Third-party terms.** Tools such as Aurora Store, Magisk, and individual store apps are governed by their own licenses and terms of service (including Google Play's). You are responsible for complying with them.

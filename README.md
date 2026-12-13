# momoBOOK Open-System Agent Skill

[![Agent Skills Standard](https://img.shields.io/badge/Agent%20Skill-Open%20Standard-111111)](./skills/momobook-open-system/SKILL.md)
[![License: MIT](https://img.shields.io/badge/License-MIT-00897B.svg)](./LICENSE)

A portable, battle-tested **AI Agent Skill** for safely backing up, rooting, unlocking, and converting the **momoBOOK 7-inch Color E-Ink e-reader** (`Moaan EPD108_A06`, Rockchip RK3566, Android 11, A/B partitions) into an open Android e-reader.

Built and verified across multiple physical devices with strict safety gates, per-device backup isolation, and zero proprietary firmware or commercial APKs included.

---

## What This Skill Teaches Your AI Agent

1. **Per-Device Backup Isolation & `waveform` First** — Always creates `backups-<serial>/` and backs up the 2 MiB Kaleido 3 `waveform.img` (`0x8000`) and `uboot_<slot>` before touching any partition.
2. **RK3566 32 MiB Read-Wall Bypass** — Patches a single AArch64 branch instruction (`0x013974`) + FIT SHA-256 to dump full 96 MiB `boot` (`ANDROID!`) and 1 MiB `vbmeta` (`AVB0`), then immediately restores and verifies stock `uboot`.
3. **Maskrom + SPL Loader Safe Flashing Rules** — Enforces `maskrom` -> `download-boot` before `write-image` and omits `--verify` for partitions above 32 MiB (`boot_b`) to prevent SPL readback aborts.
4. **Magisk v28.1 Root & `services.jar` APK Unlock** — Systemless `services.jar` patch (`MoanFunApi.buildUserVersion()`) + ART OAT `mknod c 0 0` whiteouts to remove `INSTALL_FAILED_VERIFICATION_FAILURE` cleanly.
5. **Custom E-Ink Launcher Binding** — Overrides `ro.launcher.package.name` / `ro.launcher.class.name` via Magisk `system.prop` so Home returns cleanly to your custom E-Ink launcher.
6. **Aurora Store Root Installer Fix & Bookstore Ecosystem** — Permanently fixes Aurora Store hangs (`PREFERENCE_INSTALLER_ID=2` + `REQUEST_INSTALL_PACKAGES`), automates batch installation of major Taiwan/global ebook stores, and configures **Magisk Zygisk DenyList** for root-checking stores (such as Books.com.tw / 博客來電子書).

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
        │   ├── bookstore-ecosystem.md             # 8 verified Taiwan/global ebook store Play IDs
        │   └── troubleshooting.md                 # 9 field-tested troubleshooting fixes
        └── scripts/
            ├── deploy-open-module.sh              # Magisk Systemless module + BusyBox + system.prop
            ├── fix-aurora-installer.sh            # Permanent Aurora Store Root Installer fix
            ├── batch-install-bookstores.ps1       # Automated Aurora Store batch installer
            └── enable-denylist.sh                 # Zygisk + Enforce DenyList for ebook stores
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

This repository contains **documentation and automation scripts only**—no stock firmware images, proprietary binaries, or third-party APKs are distributed. Device modification carries inherent risk; always verify your own per-device backups (`waveform`, `uboot`, `vbmeta`, `boot`) before flashing.

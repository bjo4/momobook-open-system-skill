# momoBOOK Open-System Agent Skill (`momobook-open-system`)

An unofficial, cross-agent **Agent Skill** for backing up, unlocking, rooting, and opening the **momoBOOK 7-inch Color E-Ink e-reader** (`Moaan EPD108_A06`, Rockchip RK3566, Android 11).

Written from two end-to-end modifications of real devices on one firmware build, with no hardcoded personal paths. Other firmware builds may differ.

> **Unofficial; use at your own risk.** Not affiliated with momo.com Inc., Moaan, or Rockchip; "momoBOOK" is a trademark of its owner. Use only on a device you own. Modification may void your warranty or brick the device. This skill does not cover bypassing DRM or any app's root detection. See the full [Disclaimer](../../README.md#disclaimer).

## Contents

```text
momobook-open-system/
├── SKILL.md                               # Main 6-phase runbook + Hard Safety Rules
├── README.md                              # Cross-agent installation guide
├── references/
│   ├── uboot-32mb-bypass.md               # RK3566 32 MiB read-wall bypass, Maskrom SPL rules & waveform backup
│   ├── services-jar-patch.md              # MoanFunApi.buildUserVersion() smali patch + ART OAT whiteouts
│   ├── bookstore-ecosystem.md             # Play IDs for Taiwan/Global ebook reader apps + batch flow
│   └── troubleshooting.md                 # Win11 driver, Maskrom write, Aurora hang, Magisk & waveform notes
└── scripts/
    ├── deploy-open-module.sh              # Magisk Systemless module + BusyBox + system.prop + OAT whiteouts
    ├── fix-aurora-installer.sh            # Permanent Aurora Store Root Installer fix + stuck cache recovery
    └── batch-install-bookstores.ps1       # Automated Aurora Store batch installer for ebook reader apps
```

## How to Install into Any AI Coding Agent

Unzip or copy the `momobook-open-system/` folder into your AI agent's standard skills directory:

| AI Agent | Workspace (Project) Path | Global (All Projects) Path |
| :--- | :--- | :--- |
| **Antigravity** | `.agents/skills/momobook-open-system/` | `~/.gemini/config/skills/momobook-open-system/` |
| **Claude Code** | `.claude/skills/momobook-open-system/` | `~/.claude/skills/momobook-open-system/` |
| **OpenAI Codex** | `.agents/skills/momobook-open-system/` | `~/.codex/skills/momobook-open-system/` |
| **Cursor** | `.cursor/skills/momobook-open-system/` | `~/.cursor/skills/momobook-open-system/` |
| **Gemini CLI** | `.gemini/skills/momobook-open-system/` | `~/.gemini/skills/momobook-open-system/` |

Once copied, simply tell your agent: *"幫我改機 momoBOOK"* or *"Back up and unlock my momoBOOK"*—the agent will automatically discover and follow `SKILL.md`.

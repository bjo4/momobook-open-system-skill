# Taiwan & Global Ebook Store Ecosystem Reference

## Verified Google Play Package IDs

All package IDs below are verified live against Google Play / Aurora Store on Android 11 ARM64 (`momoBOOK`):

| Store Name | Play Package ID | Recommended in Zygisk DenyList? |
| :--- | :--- | :---: |
| **博客來電子書 (Books.com.tw)** | `tw.com.books.android.ebook` | **Required** (blocks login if root detected) |
| **Rakuten Kobo** | `com.kobobooks.android` | Recommended |
| **Readmoo 讀墨看書** | `com.readmoo.mooreader.v2` | Recommended |
| **HyRead 3** | `com.hyread.reader.v3` | Recommended |
| **Pubu 飽讀電子書** | `com.nuazure.bookbuffet` | Optional |
| **BOOK☆WALKER 台灣漫讀** | `tw.com.bookwalker` | Recommended |
| **Amazon Kindle** | `com.amazon.kindle` | Optional |
| **Google Play 圖書** | `com.google.android.apps.books` | Optional |
| **KOReader (Local EPUB/PDF)** | `org.koreader.launcher` | No |
| **EinkBro (E-Ink Browser)** | `info.plateaukao.einkbro` | No |
| **Aurora Store** | `com.aurora.store` | **Never** (needs Magisk Root Installer) |

---

## Automated Batch Installation via Aurora Store

1. First run [fix-aurora-installer.sh](../scripts/fix-aurora-installer.sh) after opening Aurora Store once (anonymous login) so `PREFERENCE_INSTALLER_ID=2` (Root Installer) is active.
2. Run [batch-install-bookstores.ps1](../scripts/batch-install-bookstores.ps1):
   ```powershell
   .\scripts\batch-install-bookstores.ps1 -DeviceSerial <serial>
   ```
   The script opens each store via `market://details?id=<pkg>` inside Aurora Store, dynamically finds and taps `開啟` and `安裝` via `uiautomator dump`, and polls `pm list packages` until all packages finish silently installing.
3. After installation completes, run [enable-denylist.sh](../scripts/enable-denylist.sh) as root to register the newly installed bookstore packages in Magisk's Zygisk DenyList.

> **Important**: `magisk --denylist add <pkg>` validates that `<pkg>` is currently installed (`Invalid package / process name` otherwise). Always run `enable-denylist.sh` **after** installing the ebook stores!

# Taiwan & Global Ebook Reader Apps Reference

## Google Play Package IDs

Package IDs below were checked against Google Play / Aurora Store on Android 11 ARM64 at the time of writing. They are listed only to install each store's **official** app.

> **Note**: Some store apps check for root and may refuse to log in or open purchased books on a rooted device. That is each service's policy. This project does not provide ways to bypass DRM, license checks, or root detection; follow each store's terms of use. Using a store's account on a modified device may break its terms.

| App Name | Play Package ID |
| :--- | :--- |
| **博客來電子書 (Books.com.tw)** | `tw.com.books.android.ebook` |
| **Rakuten Kobo** | `com.kobobooks.android` |
| **Readmoo 讀墨看書** | `com.readmoo.mooreader.v2` |
| **HyRead 3** | `com.hyread.reader.v3` |
| **Pubu 飽讀電子書** | `com.nuazure.bookbuffet` |
| **BOOK☆WALKER 台灣漫讀** | `tw.com.bookwalker` |
| **Amazon Kindle** | `com.amazon.kindle` |
| **Google Play 圖書** | `com.google.android.apps.books` |
| **KOReader (Local EPUB/PDF)** | `org.koreader.launcher` |
| **EinkBro (E-Ink Browser)** | `info.plateaukao.einkbro` |
| **Aurora Store** | `com.aurora.store` |

Aurora Store downloads apps from Google Play anonymously; using it is subject to Google Play's terms of service.

---

## Automated Batch Installation via Aurora Store

1. First run [fix-aurora-installer.sh](../scripts/fix-aurora-installer.sh) after opening Aurora Store once (anonymous login) so `PREFERENCE_INSTALLER_ID=2` (Root Installer) is active.
2. Run [batch-install-bookstores.ps1](../scripts/batch-install-bookstores.ps1):
   ```powershell
   .\scripts\batch-install-bookstores.ps1 -DeviceSerial <serial>
   ```
   The script opens each store via `market://details?id=<pkg>` inside Aurora Store, dynamically finds and taps `開啟` and `安裝` via `uiautomator dump`, and polls `pm list packages` until all packages finish silently installing.

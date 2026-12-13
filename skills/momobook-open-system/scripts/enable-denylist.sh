#!/system/bin/sh
# Enable Magisk Zygisk + Enforce DenyList and register installed root-checking ebook stores.
# IMPORTANT: Run AFTER installing the target bookstore apps (magisk --denylist add requires
#            the package to exist on device). Never run PRAGMA via magisk --sqlite.
#
# Run as root:
#   adb -s <serial> shell /debug_ramdisk/su < enable-denylist.sh
set -e

MAGISK_BIN="/debug_ramdisk/magisk"
[ -x "$MAGISK_BIN" ] || MAGISK_BIN="magisk"

"$MAGISK_BIN" --sqlite 'REPLACE INTO settings (key,value) VALUES("zygisk",1);'
"$MAGISK_BIN" --denylist enable

# Remove any redundant manual su symlink in momobook_open module
rm -rf /data/adb/modules/momobook_open/system/bin

DEFAULT_STORES="tw.com.books.android.ebook com.readmoo.mooreader.v2 com.hyread.reader.v3 tw.com.bookwalker com.kobobooks.android"
INSTALLED=$(pm list packages)

for pkg in $DEFAULT_STORES "$@"; do
    if echo "$INSTALLED" | grep -q "^package:${pkg}$"; then
        "$MAGISK_BIN" --denylist add "$pkg" || true
    fi
done

echo "=== Magisk Settings ==="
"$MAGISK_BIN" --sqlite "SELECT key,value FROM settings;"
echo "=== DenyList Status ==="
"$MAGISK_BIN" --denylist status
"$MAGISK_BIN" --denylist ls
echo "DENYLIST_READY (reboot once if Zygisk was newly enabled)"

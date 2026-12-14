#!/system/bin/sh
# Permanently fix Aurora Store hanging on "Installing..." on momoBOOK:
#   1. Grant Aurora Store UID permanent Magisk Root (policy=2)
#   2. Allow REQUEST_INSTALL_PACKAGES via appops
#   3. Switch PREFERENCE_INSTALLER_ID from 0 (Session) to 2 (Root Installer)
#   4. Optionally install any pending cached Split APKs left in Aurora's Downloads cache
#
# Run as root after opening Aurora Store once:
#   adb -s <serial> shell /debug_ramdisk/su < fix-aurora-installer.sh
set -e

MAGISK_BIN="/debug_ramdisk/magisk"
[ -x "$MAGISK_BIN" ] || MAGISK_BIN="magisk"

# 1. Install any stuck cached Split APKs from Aurora Store cache first
CACHE_ROOT="/data/data/com.aurora.store/cache/Downloads"
if [ -d "$CACHE_ROOT" ]; then
    for verdir in "$CACHE_ROOT"/*/*; do
        [ -d "$verdir" ] || continue
        set -- "$verdir"/*.apk
        [ -f "$1" ] || continue
        echo "Installing cached split APKs from $verdir ..."
        TOTAL=0
        for f in "$verdir"/*.apk; do
            SZ=$(stat -c %s "$f")
            TOTAL=$((TOTAL + SZ))
        done
        SID=$(pm install-create -r -S "$TOTAL" | sed -n 's/.*\[\([0-9]*\)\].*/\1/p')
        for f in "$verdir"/*.apk; do
            NAME=$(basename "$f")
            SZ=$(stat -c %s "$f")
            pm install-write -S "$SZ" "$SID" "$NAME" "$f"
        done
        pm install-commit "$SID" && rm -rf "$verdir"
    done
fi

# 2. Grant Aurora Store UID permanent Magisk Root policy
UID=$(pm list packages -U | grep 'package:com.aurora.store ' | sed 's/.*uid://')
if [ -n "$UID" ]; then
    "$MAGISK_BIN" --sqlite "REPLACE INTO policies (uid,policy,until,logging,notification) VALUES($UID,2,0,1,1);"
    echo "Granted Magisk Root to Aurora Store (uid=$UID)"
fi

# 3. Allow unknown-sources install permission & switch to Root Installer (ID=2)
appops set com.aurora.store REQUEST_INSTALL_PACKAGES allow
am force-stop com.aurora.store

PREF=$(ls /data/data/com.aurora.store/shared_prefs/*preferences*.xml 2>/dev/null | head -n 1 || true)
if [ -n "$PREF" ] && [ -f "$PREF" ]; then
    if grep -q 'name="PREFERENCE_INSTALLER_ID"' "$PREF"; then
        sed -i 's/name="PREFERENCE_INSTALLER_ID" value="[0-9]*"/name="PREFERENCE_INSTALLER_ID" value="2"/' "$PREF"
    else
        sed -i 's|</map>|    <int name="PREFERENCE_INSTALLER_ID" value="2" />\n</map>|' "$PREF"
    fi
    grep 'PREFERENCE_INSTALLER_ID' "$PREF"
else
    echo "NOTE: Open Aurora Store once (anonymous sign-in), then re-run this script to write PREFERENCE_INSTALLER_ID=2."
fi

echo "AURORA_INSTALLER_FIXED"

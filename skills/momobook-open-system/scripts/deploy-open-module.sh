#!/system/bin/sh
# Deploy or update the Magisk Systemless module for momoBOOK open-system mod.
# Run as root: adb -s <serial> shell /debug_ramdisk/su < deploy-open-module.sh
#
# Optional staged files in /data/local/tmp/ before running:
#   - busybox              (Magisk lib/arm64-v8a/libbusybox.so — recommended on fresh root)
#   - services_patched.jar (required to unlock INSTALL_FAILED_VERIFICATION_FAILURE)
#   - NoLauncher.apk       (optional: custom launcher matching LAUNCHER_PKG below)
#   - Magisk.apk           (optional: Magisk Manager v28.1)
set -e

MOD=/data/adb/modules/momobook_open
LAUNCHER_PKG="${LAUNCHER_PKG:-com.saranomy.nolauncher.eink}"
LAUNCHER_CLS="${LAUNCHER_CLS:-com.saranomy.nolauncher.NoLauncher}"
MAGISK_BIN="/debug_ramdisk/magisk"
[ -x "$MAGISK_BIN" ] || MAGISK_BIN="magisk"

# 1. Bootstrap Magisk BusyBox on fresh root
if [ -f /data/local/tmp/busybox ]; then
    mkdir -p /data/adb/magisk
    cp /data/local/tmp/busybox /data/adb/magisk/busybox
    chmod 755 /data/adb/magisk /data/adb/magisk/busybox
    rm -f /data/local/tmp/busybox
fi

# 2. Create module skeleton
mkdir -p "$MOD/system/framework/oat/arm64" "$MOD/system/app/Magisk"

cat <<'EOF' > "$MOD/module.prop"
id=momobook_open
name=momoBOOK Open System
version=v1.2
versionCode=3
author=community
description=Systemless services.jar APK unlock, custom E-Ink launcher binding, and Magisk for momoBOOK
EOF

cat <<EOF > "$MOD/system.prop"
ro.launcher.package.name=$LAUNCHER_PKG
ro.launcher.class.name=$LAUNCHER_CLS
EOF

# 3. Deploy patched services.jar + ART OAT character-device 0 0 whiteouts
if [ -f /data/local/tmp/services_patched.jar ]; then
    cp /data/local/tmp/services_patched.jar "$MOD/system/framework/services.jar"
    chmod 644 "$MOD/system/framework/services.jar"
    rm -f "$MOD/system/framework/oat/arm64/services.odex" \
          "$MOD/system/framework/oat/arm64/services.vdex" \
          "$MOD/system/framework/oat/arm64/services.art"
    mknod "$MOD/system/framework/oat/arm64/services.odex" c 0 0
    mknod "$MOD/system/framework/oat/arm64/services.vdex" c 0 0
    mknod "$MOD/system/framework/oat/arm64/services.art"  c 0 0
    rm -f /data/local/tmp/services_patched.jar \
          /data/dalvik-cache/arm64/*services* \
          /data/dalvik-cache/arm/*services*
fi

# 4. Stage optional system APKs (make sure NoLauncher.apk matches LAUNCHER_PKG!)
if [ -f /data/local/tmp/NoLauncher.apk ]; then
    mkdir -p "$MOD/system/app/NoLauncher"
    cp /data/local/tmp/NoLauncher.apk "$MOD/system/app/NoLauncher/NoLauncher.apk"
    chmod 755 "$MOD/system/app/NoLauncher"
    chmod 644 "$MOD/system/app/NoLauncher/NoLauncher.apk"
    rm -f /data/local/tmp/NoLauncher.apk
fi

if [ -f /data/local/tmp/Magisk.apk ]; then
    cp /data/local/tmp/Magisk.apk "$MOD/system/app/Magisk/Magisk.apk"
    chmod 644 "$MOD/system/app/Magisk/Magisk.apk"
    rm -f /data/local/tmp/Magisk.apk
fi

# Never keep a manual system/bin/su inside module so Magisk Zygisk DenyList can hide su cleanly
rm -rf "$MOD/system/bin"

chmod 755 "$MOD" "$MOD/system" "$MOD/system/framework" "$MOD/system/framework/oat" \
          "$MOD/system/framework/oat/arm64" "$MOD/system/app" "$MOD/system/app/Magisk"
chmod 644 "$MOD/module.prop" "$MOD/system.prop"
chcon -R u:object_r:system_file:s0 "$MOD/system"

# 5. Pre-enable Magisk Zygisk & Enforce DenyList (activates after reboot)
"$MAGISK_BIN" --sqlite 'REPLACE INTO settings (key,value) VALUES("zygisk",1);'
"$MAGISK_BIN" --denylist enable

mkdir -p /sdcard/Books
ls -la "$MOD" "$MOD/system/framework" "$MOD/system/framework/oat/arm64"
echo "MOMOBOOK_OPEN_MODULE_READY (reboot required)"

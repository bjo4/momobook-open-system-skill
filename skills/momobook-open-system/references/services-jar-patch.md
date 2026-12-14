# Patching `services.jar` to Unlock APK Installation

## Root Cause

Stock momoBOOK firmware blocks third-party APK installations (`adb install` and on-device package installers) with `INSTALL_FAILED_VERIFICATION_FAILURE`.

In `/system/framework/services.jar`, `com.android.server.pm.PackageManagerService$InstallParams` calls `MoanFunApi.buildUserVersion()` and rejects any non-whitelisted APK on user builds.

---

## Step-by-Step Patch Procedure

### 1. Pull Stock `services.jar`
```powershell
.\tools\platform-tools\adb.exe pull /system/framework/services.jar tools\services.jar
```

### 2. Extract DEX & Disassemble with `baksmali`
Unzip `tools\services.jar` into `tools\services_dex\` to obtain `classes.dex` (and `classes2.dex`, etc.). Locate the DEX containing `PackageManagerService$InstallParams` and disassemble it:

```powershell
& "$env:JAVA_HOME\bin\java.exe" -jar tools\smali\baksmali.jar d tools\services_dex\classes2.dex -o tools\services_smali
```

### 3. Patch `PackageManagerService$InstallParams.smali`
Search `tools\services_smali\` for `MoanFunApi;->buildUserVersion`.

In `com/android/server/pm/PackageManagerService$InstallParams.smali` (around line `1266` on stock firmware):
```smali
# BEFORE:
invoke-static {}, ...MoanFunApi;->buildUserVersion()Z
move-result v3
if-eqz v3, :cond_cd

# AFTER:
invoke-static {}, ...MoanFunApi;->buildUserVersion()Z
move-result v3
goto :cond_cd
```
(Replace the conditional jump `if-eqz v3, :cond_cd` with unconditional `goto :cond_cd` so the vendor block is skipped cleanly.)

### 4. Reassemble DEX & Repack `services_patched.jar`
```powershell
& "$env:JAVA_HOME\bin\java.exe" -jar tools\smali\smali.jar a tools\services_smali -o tools\services_dex\classes2.dex
```
Repack all `classes*.dex` and `META-INF/` from `tools\services.jar` into `tools\services_patched.jar` (standard ZIP/JAR archive, uncompressed/deflated DEX entries).

---

## Critical Deployment Detail: ART OAT Whiteouts

Android 11 loads precompiled `/system/framework/oat/arm64/services.{art,odex,vdex}` by default, which would **ignore** the patched `services.jar` unless masked!

Inside the Magisk Systemless module (`/data/adb/modules/momobook_open/system/framework/oat/arm64/`), you **must** create character-device `0 0` whiteouts and clear stale dalvik-cache:
```sh
mknod "$MOD/system/framework/oat/arm64/services.odex" c 0 0
mknod "$MOD/system/framework/oat/arm64/services.vdex" c 0 0
mknod "$MOD/system/framework/oat/arm64/services.art"  c 0 0
rm -f /data/dalvik-cache/arm64/*services* /data/dalvik-cache/arm/*services*
```
Reboot once; first boot takes ~15 seconds longer while ART compiles the patched `services.jar`. After that, `adb install -r` works natively for all APKs.

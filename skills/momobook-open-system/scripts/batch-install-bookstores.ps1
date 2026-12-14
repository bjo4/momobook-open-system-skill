# Batch-install major Taiwan & Global ebook stores via Aurora Store (Root Installer).
# Prerequisites:
#   1. Aurora Store installed, opened once (anonymous login), and fixed with fix-aurora-installer.sh
#   2. Device connected over ADB with screen unlocked
#
# Example:
#   .\batch-install-bookstores.ps1 -DeviceSerial <YOUR_SERIAL> -AdbPath .\tools\platform-tools\adb.exe

param(
    [string]$DeviceSerial = "",
    [string]$AdbPath = "adb.exe",
    [string[]]$Packages = @(
        "tw.com.books.android.ebook",
        "com.kobobooks.android",
        "com.readmoo.mooreader.v2",
        "com.hyread.reader.v3",
        "com.nuazure.bookbuffet",
        "tw.com.bookwalker",
        "com.amazon.kindle",
        "com.google.android.apps.books"
    )
)

function Invoke-Adb([string[]]$AdbArgs) {
    if ($DeviceSerial) {
        & $AdbPath -s $DeviceSerial @AdbArgs
    } else {
        & $AdbPath @AdbArgs
    }
}

function Tap-UiText([string[]]$Labels) {
    Invoke-Adb @("shell", "uiautomator", "dump", "/data/local/tmp/ui.xml") | Out-Null
    $xml = (Invoke-Adb @("shell", "cat", "/data/local/tmp/ui.xml")) -join "`n"
    foreach ($label in $Labels) {
        $pattern = 'text="' + [regex]::Escape($label) + '"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"'
        $m = [regex]::Match($xml, $pattern)
        if ($m.Success) {
            $cx = [int](([int]$m.Groups[1].Value + [int]$m.Groups[3].Value) / 2)
            $cy = [int](([int]$m.Groups[2].Value + [int]$m.Groups[4].Value) / 2)
            Invoke-Adb @("shell", "input", "tap", "$cx", "$cy") | Out-Null
            return "$label @ ($cx,$cy)"
        }
    }
    return "NOT_FOUND"
}

$installedNow = (Invoke-Adb @("shell", "pm", "list", "packages")) -join "`n"
$todo = $Packages | Where-Object { $installedNow -notmatch [regex]::Escape("package:$_") }

if ($todo.Count -eq 0) {
    Write-Output "All requested ebook store apps are already installed."
    exit 0
}

foreach ($pkg in $todo) {
    Invoke-Adb @("shell", "am", "start", "-a", "android.intent.action.VIEW", "-d", "market://details?id=$pkg", "com.aurora.store") | Out-Null
    Start-Sleep -Seconds 3
    $r1 = Tap-UiText @("開啟", "Open")
    Start-Sleep -Seconds 6
    $r2 = Tap-UiText @("安裝", "Install")
    Write-Output "$pkg -> $r1 -> $r2"
    Start-Sleep -Seconds 2
}

Write-Output "Waiting for Aurora Store Root Installer to finish ($($todo.Count) apps)..."
for ($i = 0; $i -lt 24; $i++) {
    Start-Sleep -Seconds 10
    $cur = (Invoke-Adb @("shell", "pm", "list", "packages")) -join "`n"
    $done = ($todo | Where-Object { $cur -match [regex]::Escape("package:$_") }).Count
    Write-Output "Progress: $done / $($todo.Count) installed"
    if ($done -eq $todo.Count) { break }
}

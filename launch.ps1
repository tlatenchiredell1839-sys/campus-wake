param(
    [switch]$ForceShow
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$htmlPath  = Join-Path $scriptDir "index.html"

function Test-Internet {
    try {
        $resp = Invoke-WebRequest -Uri "http://www.msftconnecttest.com/connecttest.txt" -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop
        return ($resp.Content.Trim() -eq "Microsoft Connect Test")
    } catch {
        return $false
    }
}

# 等几秒让网卡完成连接
Start-Sleep -Seconds 3

$isOnline = Test-Internet

# 如果已经联网且不是强制预览模式，直接静默退出
if ($isOnline -and -not $ForceShow) {
    exit 0
}

$stateParam = if ($isOnline) { "1" } else { "0" }
$fileUri = "file:///" + ($htmlPath -replace "\\", "/") + "?online=$stateParam"

# 优先使用 Chrome 或 Edge 的 --app 模式，呈无地址栏的桌面弹窗效果
$browsers = @(
    "C:\Program Files\Google\Chrome\Application\chrome.exe",
    "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
    "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
    "C:\Program Files\Microsoft\Edge\Application\msedge.exe"
)

$browserExe = $browsers | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($browserExe) {
    Start-Process -FilePath $browserExe -ArgumentList "--app=$fileUri", "--window-size=520,670"
} else {
    Start-Process $fileUri
}

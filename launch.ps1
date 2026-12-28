param(
    [switch]$ForceShow,
    [switch]$NoAutoLogin
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$htmlPath  = Join-Path $scriptDir "index.html"
$cfgPath   = Join-Path $scriptDir "config.local.json"

# 读取本地配置（含账号密码，不上传 GitHub）
$cfg = $null
if (Test-Path $cfgPath) {
    try {
        $cfg = Get-Content -Path $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        $cfg = $null
    }
}

$portalHost = if ($cfg -and $cfg.portalHost) { $cfg.portalHost } else { "YOUR_PORTAL_IP" }
$portalPort = if ($cfg -and $cfg.portalPort) { $cfg.portalPort } else { 801 }
$carrierLabel = if ($cfg -and $cfg.carrierLabel) { $cfg.carrierLabel } else { "中国移动" }

function Get-DrComStatus {
    param([string]$HostIp)
    try {
        $resp = Invoke-WebRequest -Uri "http://$HostIp/drcom/chkstatus?callback=dr1003" -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop
        $text = $resp.Content
        $isOnline = ($text -match '"result"\s*:\s*1')
        $ip = ""
        if ($text -match '"v46ip"\s*:\s*"([^"]+)"' -and $matches[1] -ne "") {
            $ip = $matches[1]
        } elseif ($text -match '"v4ip"\s*:\s*"([^"]+)"') {
            $ip = $matches[1]
        }
        $uid = ""
        if ($text -match '"uid"\s*:\s*"([^"]*)"') {
            $uid = $matches[1]
        }
        $mac = "000000000000"
        if ($text -match '"olmac"\s*:\s*"([^"]+)"') {
            $mac = $matches[1]
        }
        return @{
            Reachable = $true
            Online    = $isOnline
            Ip        = $ip
            Uid       = $uid
            Mac       = $mac
        }
    } catch {
        return @{
            Reachable = $false
            Online    = $false
            Ip        = ""
            Uid       = ""
            Mac       = "000000000000"
        }
    }
}

function Test-Internet {
    try {
        $resp = Invoke-WebRequest -Uri "http://www.msftconnecttest.com/connecttest.txt" -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop
        return ($resp.Content.Trim() -eq "Microsoft Connect Test")
    } catch {
        return $false
    }
}

function Invoke-DrComLogin {
    param(
        [pscustomobject]$Config,
        [string]$ClientIp,
        [string]$ClientMac
    )
    if (-not $Config -or [string]::IsNullOrWhiteSpace($Config.account) -or [string]::IsNullOrWhiteSpace($Config.password)) {
        return @{ Success = $false; Msg = "未找到 config.local.json 本地账号配置" }
    }

    $fullAccount = "$($Config.account)$($Config.carrierSuffix)"
    $encPass = [System.Uri]::EscapeDataString($Config.password)
    $encIp   = [System.Uri]::EscapeDataString($ClientIp)
    $mac     = if ($ClientMac) { $ClientMac } else { "000000000000" }

    # 依次兼容 Dr.COM ePortal 801 常见的两种账号格式：",0,学号@cmcc" 与 "学号@cmcc"
    $candidates = @(
        ",0,$fullAccount",
        $fullAccount
    )

    $lastMsg = "认证请求未成功"
    foreach ($acct in $candidates) {
        $encAcct = [System.Uri]::EscapeDataString($acct)
        $url = "http://$($Config.portalHost):$($Config.portalPort)/eportal/portal/login" +
               "?callback=dr1003&login_method=1&user_account=$encAcct&user_password=$encPass" +
               "&wlan_user_ip=$encIp&wlan_user_ipv6=&wlan_user_mac=$mac&wlan_ac_ip=&wlan_ac_name=" +
               "&jsVersion=4.1.3&terminal_type=1&lang=zh-cn"
        try {
            $resp = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 6 -ErrorAction Stop
            $body = $resp.Content
            if ($body -match '"result"\s*:\s*1') {
                return @{ Success = $true; Msg = "已自动直连 $carrierLabel" }
            }
            if ($body -match '"msg"\s*:\s*"([^"]*)"') {
                $lastMsg = $matches[1]
            }
        } catch {
            $lastMsg = $_.Exception.Message
        }
    }

    return @{ Success = $false; Msg = $lastMsg }
}

# 等待网卡先连接 Wi-Fi / 有线网
Start-Sleep -Seconds 2

$status = Get-DrComStatus -HostIp $portalHost
$isOnline = $status.Online
$autoLogged = $false
$msg = ""

# 没查到内网状态（比如回家连了家里 Wi-Fi）时用外网探测兜底
if (-not $status.Reachable) {
    $isOnline = Test-Internet
    # 在校外且已联网，非强制预览时直接静默退出，不打扰你
    if ($isOnline -and -not $ForceShow) {
        exit 0
    }
}

# 仅在确实连上校园网（$status.Reachable）且未认证时，才尝试自动登录
if ($status.Reachable -and -not $isOnline -and -not $NoAutoLogin -and $cfg) {
    # 获取本机 IPv4 兜底
    $clientIp = $status.Ip
    if ([string]::IsNullOrWhiteSpace($clientIp)) {
        $localIp = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
            Where-Object { $_.IPAddress -like "10.*" -or $_.IPAddress -like "172.*" -or $_.IPAddress -like "192.168.*" } |
            Select-Object -First 1 -ExpandProperty IPAddress
        $clientIp = if ($localIp) { $localIp } else { "" }
    }

    $loginRes = Invoke-DrComLogin -Config $cfg -ClientIp $clientIp -ClientMac $status.Mac
    $msg = $loginRes.Msg

    Start-Sleep -Milliseconds 800
    $recheck = Get-DrComStatus -HostIp $portalHost
    if ($recheck.Online -or $loginRes.Success -or (Test-Internet)) {
        $isOnline = $true
        $autoLogged = $true
        $status = $recheck
    }
}

# 弹窗模式：已自动连上也给你展示一次绿色「已就绪」仪式感 + 一键打开 FlClash
$stateParam = if ($isOnline) { "1" } else { "0" }
$autoParam  = if ($autoLogged) { "1" } else { "0" }
$encCarrier = [System.Uri]::EscapeDataString($carrierLabel)
$encMsg     = [System.Uri]::EscapeDataString($msg)
$encIpParam = [System.Uri]::EscapeDataString($status.Ip)

$fileUri = "file:///" + ($htmlPath -replace "\\", "/") +
           "?online=$stateParam&auto=$autoParam&carrier=$encCarrier&ip=$encIpParam&msg=$encMsg"

$browsers = @(
    "C:\Program Files\Google\Chrome\Application\chrome.exe",
    "C:\Program Files (x86)\Google\Chrome\Application\chrome.exe",
    "$env:LOCALAPPDATA\Google\Chrome\Application\chrome.exe",
    "C:\Program Files\Microsoft\Edge\Application\msedge.exe",
    "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"
)

$browserExe = $browsers | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($browserExe) {
    Start-Process -FilePath $browserExe -ArgumentList "--app=$fileUri", "--window-size=520,670"
} else {
    Start-Process $fileUri
}

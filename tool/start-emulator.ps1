# Start a stopped Android emulator with a working DNS server from Windows.
# -CheckOnly verifies the setup without starting or stopping any device.
param(
    [ValidatePattern('^[A-Za-z0-9_.-]+$')]
    [string] $Avd = 'Pixel_9a',
    [switch] $CheckOnly
)

$ErrorActionPreference = 'Stop'
$sdk = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA\Android\Sdk") |
    Where-Object { $_ -and (Test-Path -LiteralPath "$_\emulator\emulator.exe") } |
    Select-Object -First 1
if (!$sdk) { throw 'Android Emulator not found. Check ANDROID_HOME.' }
$emulator = Join-Path $sdk 'emulator\emulator.exe'
$adb = Join-Path $sdk 'platform-tools\adb.exe'
if (@(& $emulator -list-avds) -notcontains $Avd) {
    throw "Android virtual device '$Avd' was not found."
}

$servers = Get-NetIPConfiguration |
    Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' } |
    ForEach-Object { $_.DNSServer.ServerAddresses } |
    Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' -and $_ -notmatch '^(127\.|0\.)' } |
    Select-Object -Unique
$dns = foreach ($server in $servers) {
    try {
        $addresses = Resolve-DnsName -Name 'googleads.g.doubleclick.net' -Type A -Server $server -DnsOnly -QuickTimeout
        if ($addresses | Where-Object { $_.IPAddress -and $_.IPAddress -notmatch '^(127\.|0\.)' }) {
            $server
            break
        }
    } catch {
        continue
    }
}
if (!$dns) { throw 'No working IPv4 DNS server found on the current network.' }
Write-Output "Verified Windows DNS server $dns for $Avd."
if ($CheckOnly) { return }

foreach ($line in (& $adb devices)) {
    if ($line -match '^(emulator-\d+)\s+device') {
        $serial = $Matches[1]
        $running = & $adb -s $serial emu avd name | Select-Object -First 1
        if ($running -and $running.Trim() -eq $Avd) {
            Write-Output "$Avd is already running. No changes made."
            return
        }
    }
}
& $emulator -avd $Avd -dns-server $dns -no-snapshot-load

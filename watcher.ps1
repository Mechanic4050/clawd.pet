
$baseDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$settingsPath = Join-Path $baseDir "settings.json"
$baseUrl = "http://127.0.0.1:8765"

Add-Type -TypeDefinition "
using System;
using System.Runtime.InteropServices;
public static class UserIdle {
    [StructLayout(LayoutKind.Sequential)]
    struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
    [DllImport(""user32.dll"")]
    static extern bool GetLastInputInfo(ref LASTINPUTINFO plii);
    public static double GetIdleSeconds() {
        LASTINPUTINFO info = new LASTINPUTINFO();
        info.cbSize = (uint)Marshal.SizeOf(info);
        if (!GetLastInputInfo(ref info)) return 0;
        return unchecked((uint)Environment.TickCount - info.dwTime) / 1000.0;
    }
}
"

function Get-Config {
    $def = @{
        cpuEnabled = $true; cpuThreshold = 80; gpuEnabled = $true; gpuThreshold = 80
        ramEnabled = $true; ramThreshold = 80; diskEnabled = $true; diskThresholdFreePercent = 15
        alertCooldownSec = 25; pollIntervalSec = 3; movePromptChance = 5; powerSave = $false; statsEnabled = $true; moveIntervalMin = 40
        language = "ru"; newYear = $false
    }
    if (Test-Path $settingsPath) {
        try {
            $raw = Get-Content $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($k in @($def.Keys)) { if ($null -ne $raw.PSObject.Properties[$k]) { $def[$k] = $raw.$k } }
        } catch { }
    }
    return $def
}

$codeApps = @("Arduino IDE", "arduino", "arduino_debug")
$games = @("Mindustry", "People Playground", "PeoplePlayground", "Powder", "PowderToy", "hl2", "Terraria", "cs2", "dota2", "TslGame", "SC2_x64", "StarCraft", "BongoCat")
$script:Q = @{
    ru = @{
        gpu = @("ВИДЮХА КИПИТ, ПОМОГИ ЕЙ!", "ЭЙ, ВИДЕОКАРТА УЖЕ НЕ ВЫВОЗИТ!", "ТЫ ЧТО ТАМ ЗАПУСТИЛ?!", "ГРАФИЧЕСКИЙ ПРОЦЕССОР ПРОСИТ ПОЩАДЫ!")
        ram = @("ОПЕРАТИВКИ НЕ ХВАТАЕТ!", "ТЫ СКОЛЬКО ВСЕГО ОТКРЫЛ?!", "ПАМЯТЬ ЗАКАНЧИВАЕТСЯ, НАЧИНАЙ УБИРАТЬСЯ!", "Я НЕ МОГУ ДЫШАТЬ В ЭТИХ 200 МЕГАБАЙТАХ!")
        disk = @("У ТЕБЯ ДИСК ЗАБИТ!", "КУДА ТЫ ДЕЛ ВСЁ СВОБОДНОЕ МЕСТО?!", "МЕСТО ЗАКАНЧИВАЕТСЯ!")
        cpu = @("Проц кипит руби компутер!")
        move = @("Перетащи меня в другой угол, тут душно!", "Эй, смени мне локацию на экране!")
        newyear = @("С наступающим!", "С Новым годом!", "Пора доставать мандарины!")
    }
    en = @{
        gpu = @("GPU IS BOILING, HELP IT!", "HEY, THE VIDEO CARD CAN'T TAKE IT ANYMORE!", "WHAT DID YOU JUST LAUNCH?!", "THE GRAPHICS CARD BEGS FOR MERCY!")
        ram = @("OUT OF MEMORY!", "HOW MANY THINGS DID YOU OPEN?!", "MEMORY IS RUNNING OUT, START CLEANING UP!", "I CAN'T BREATHE IN THESE 200 MEGABYTES!")
        disk = @("YOUR DISK IS FULL!", "WHERE DID ALL THE FREE SPACE GO?!", "RUNNING OUT OF SPACE!")
        cpu = @("CPU is boiling, turn the computer off!")
        move = @("Drag me to another corner, it's stuffy here!", "Hey, change my spot on the screen!")
        newyear = @("Happy New Year!", "Time for tangerines!", "Happy holidays!")
    }
}
function Get-Quote($name) {
    $lang = "ru"
    if ($cfg -and $cfg.language -eq "en") { $lang = "en" }
    return $script:Q[$lang][$name]
}

$diskAlertedEpisode = $false; $lastAlertTime = [DateTime]::MinValue; $lastMovePrompt = [DateTime]::Now; $lastAlertWasLoad = $false
$lastStateSent = ""; $lastMsgSent = ""; $pendingAlerts = @{}

function Send-Clawd($state, $msg) {
    if ($script:lastStateSent -eq $state -and $script:lastMsgSent -eq $msg) { return }
    try {
        $uri = "$baseUrl/$state"
        if (-not [string]::IsNullOrEmpty($msg)) { $uri = "$uri`?msg=" + [System.Uri]::EscapeDataString($msg) }
        Invoke-WebRequest -Uri $uri -UseBasicParsing -TimeoutSec 1 | Out-Null
        $script:lastStateSent = $state; $script:lastMsgSent = $msg
    } catch { }
}

function Send-Stats($cpu, $ram, $gpu) {
    try {
        $gv = if ($null -ne $gpu) { [int][Math]::Round([double]$gpu) } else { "x" }
        $uri = "$baseUrl/stats?cpu=" + [int][Math]::Round([double]$cpu) + "&ram=" + [int][Math]::Round([double]$ram) + "&gpu=$gv"
        Invoke-WebRequest -Uri $uri -UseBasicParsing -TimeoutSec 1 | Out-Null
    } catch { }
}

# Загрузка GPU: сначала счётчики Windows, потом запасной путь через WMI (работает и на русской Windows,
# и на встроенной Intel HD/UHD/Iris, если драйвер отдаёт счётчики GPU Engine).
$script:gpuMode = ""; $script:gpuSkip = 0
function Join-GpuEngines($pairs) {
    # $pairs: список @(имя_экземпляра, значение). Внутри одного движка суммируем процессы, между движками берём максимум (как Диспетчер задач)
    $perEngine = @{}
    foreach ($p in $pairs) {
        $key = [string]$p[0]
        if ($key -match '_luid_(.+?)_engtype') { $key = $Matches[1] }
        $perEngine[$key] = [double]$perEngine[$key] + [double]$p[1]
    }
    if ($perEngine.Count -eq 0) { return $null }
    $max = ($perEngine.Values | Measure-Object -Maximum).Maximum
    return [Math]::Min(100, [Math]::Round($max, 1))
}
function Get-GpuViaCounter {
    try {
        $samples = (Get-Counter "\GPU Engine(*engtype_3D)\Utilization Percentage" -ErrorAction Stop).CounterSamples
        if (-not $samples) { return $null }
        return (Join-GpuEngines @($samples | ForEach-Object { , @($_.InstanceName, $_.CookedValue) }))
    } catch { return $null }
}
function Get-GpuViaCim {
    try {
        $rows = Get-CimInstance -Namespace root\cimv2 -ClassName Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -ErrorAction Stop |
            Where-Object { $_.Name -match 'engtype_3D' }
        if (-not $rows) { return $null }
        return (Join-GpuEngines @($rows | ForEach-Object { , @($_.Name, $_.UtilizationPercentage) }))
    } catch { return $null }
}
function Get-GpuUsage {
    if ($script:gpuMode -eq "none") {
        # драйвер не отдаёт данные: не долбим систему каждый цикл, перепроверяем редко
        $script:gpuSkip++
        if ($script:gpuSkip -lt 60) { return $null }
        $script:gpuSkip = 0; $script:gpuMode = ""
    }
    if ($script:gpuMode -ne "cim") {
        $v = Get-GpuViaCounter
        if ($null -ne $v) { $script:gpuMode = "counter"; return $v }
    }
    if ($script:gpuMode -ne "counter") {
        $v = Get-GpuViaCim
        if ($null -ne $v) { $script:gpuMode = "cim"; return $v }
    }
    if ($script:gpuMode -eq "") { $script:gpuMode = "none"; $script:gpuSkip = 0 }
    return $null
}


while ($true) {
    $cfg = Get-Config
    $isUserAway = ([UserIdle]::GetIdleSeconds() -gt 90)
    $now = [DateTime]::Now

    $cpu = 0
    if ($cfg.cpuEnabled -or $cfg.statsEnabled) {
        try { $cpu = (Get-Counter "\Processor(_Total)% Processor Time" -ErrorAction Stop).CounterSamples[0].CookedValue }
        catch { $cpu = (Get-CimInstance Win32_Processor).LoadPercentage }
    }

    $gpu = if ($cfg.gpuEnabled -or $cfg.statsEnabled) { Get-GpuUsage } else { $null }

    $ramPct = 0
    if ($cfg.ramEnabled -or $cfg.statsEnabled) {
        $os = Get-CimInstance Win32_OperatingSystem
        $ramPct = [Math]::Round((($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / $os.TotalVisibleMemorySize) * 100, 1)
    }

    $diskFreePct = 100
    if ($cfg.diskEnabled) {
        $sysDrive = $env:SystemDrive.TrimEnd(":")
        $vol = Get-PSDrive -Name $sysDrive -ErrorAction SilentlyContinue
        if ($vol -and ($vol.Used + $vol.Free) -gt 0) { $diskFreePct = [Math]::Round(($vol.Free / ($vol.Used + $vol.Free)) * 100, 1) }
    }

    if ($cfg.statsEnabled) { Send-Stats $cpu $ramPct $gpu }

    if ($cfg.gpuEnabled -and $null -ne $gpu -and $gpu -gt 95) { $pendingAlerts["gpu_crit"] = @{ prio = 1; state = "critical"; msg = ((Get-Quote "gpu") | Get-Random); ts = $now } } else { $pendingAlerts.Remove("gpu_crit") }
    if ($cfg.ramEnabled -and $ramPct -gt 95) { $pendingAlerts["ram_crit"] = @{ prio = 2; state = "critical"; msg = ((Get-Quote "ram") | Get-Random); ts = $now } } else { $pendingAlerts.Remove("ram_crit") }
    if ($cfg.cpuEnabled -and $cpu -gt $cfg.cpuThreshold) { $pendingAlerts["cpu_crit"] = @{ prio = 3; state = "attention"; msg = ((Get-Quote "cpu") | Get-Random); ts = $now } } else { $pendingAlerts.Remove("cpu_crit") }

    if ($cfg.diskEnabled) {
        $warnThr = [double]$cfg.diskThresholdFreePercent
        if ($diskFreePct -gt ($warnThr + 2)) { $diskAlertedEpisode = $false; $pendingAlerts.Remove("disk") }
        elseif (-not $diskAlertedEpisode -and $diskFreePct -lt $warnThr) {
            $p = if ($diskFreePct -lt 5) { 4 } else { 5 }
            $pendingAlerts["disk"] = @{ prio = $p; state = "attention"; msg = ((Get-Quote "disk") | Get-Random); ts = $now; once = $true }
        }
    } else { $pendingAlerts.Remove("disk") }

    if ($cfg.gpuEnabled -and $null -ne $gpu -and $gpu -gt $cfg.gpuThreshold -and $gpu -le 95) { $pendingAlerts["gpu_warn"] = @{ prio = 5; state = "attention"; msg = ((Get-Quote "gpu") | Get-Random); ts = $now } } else { $pendingAlerts.Remove("gpu_warn") }
    if ($cfg.ramEnabled -and $ramPct -gt $cfg.ramThreshold -and $ramPct -le 95) { $pendingAlerts["ram_warn"] = @{ prio = 5; state = "attention"; msg = ((Get-Quote "ram") | Get-Random); ts = $now } } else { $pendingAlerts.Remove("ram_warn") }

    foreach ($k in @($pendingAlerts.Keys)) { if (($now - $pendingAlerts[$k].ts).TotalSeconds -gt 120) { $pendingAlerts.Remove($k) } }

    $justRecovered = ($lastAlertWasLoad -and ($lastStateSent -eq "attention" -or $lastStateSent -eq "critical") -and $pendingAlerts.Count -eq 0 -and -not $isUserAway)

    if ($isUserAway) {
        Send-Clawd "idle" ""
    } else {
        $topAlert = $pendingAlerts.Values | Sort-Object prio | Select-Object -First 1
        $cooldownOk = (($now - $lastAlertTime).TotalSeconds -ge [double]$cfg.alertCooldownSec)
        if ($null -ne $topAlert -and ($cooldownOk -or $topAlert.prio -le 2)) {
            Send-Clawd $topAlert.state $topAlert.msg
            $lastAlertTime = $now
            $lastAlertWasLoad = (-not $topAlert.once)
            if ($topAlert.once) { $diskAlertedEpisode = $true; $pendingAlerts.Remove("disk") }
        } else {
            $allProcs = Get-Process
            $runningGames = $allProcs | Where-Object { $games -contains $_.ProcessName }
            $runningCode = $allProcs | Where-Object { $codeApps -contains $_.ProcessName }
            if ($justRecovered) { Send-Clawd "done" ""; $lastAlertWasLoad = $false }
            elseif ($runningCode) { Send-Clawd "coding" "" }
            elseif ($runningGames) { Send-Clawd "working" "" }
            elseif ($cfg.newYear -and $cooldownOk -and (Get-Random -Minimum 1 -Maximum 101) -le 4) { Send-Clawd "idle" ((Get-Quote "newyear") | Get-Random); $lastAlertTime = $now }
            elseif ($cooldownOk -and (($now - $lastMovePrompt).TotalMinutes -ge [double]$cfg.moveIntervalMin) -and (Get-Random -Minimum 1 -Maximum 101) -le [int]$cfg.movePromptChance) { Send-Clawd "idle" ((Get-Quote "move") | Get-Random); $lastAlertTime = $now; $lastMovePrompt = $now }
            else { Send-Clawd "idle" "" }
        }
    }

    $sleep = [int]$cfg.pollIntervalSec
    if ($cfg.powerSave) { $sleep = [Math]::Max($sleep * 2, 6) }
    Start-Sleep -Seconds $sleep
}


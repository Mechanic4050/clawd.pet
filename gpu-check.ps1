# Диагностика GPU для Clawd. Запусти gpu-check.bat и пришли текст из gpu-check.txt
$script:out = New-Object System.Collections.ArrayList
function Log($s) { [void]$script:out.Add([string]$s); Write-Host $s }

Log "=== Система ==="
Log ("Windows: " + (Get-CimInstance Win32_OperatingSystem).Caption + " | сборка " + [Environment]::OSVersion.Version)

Log ""
Log "=== Видеоадаптеры ==="
Get-CimInstance Win32_VideoController | ForEach-Object { Log ($_.Name + " | драйвер " + $_.DriverVersion + " | дата " + $_.DriverDate) }

Log ""
Log "=== Модель драйвера (dxdiag, подожди несколько секунд) ==="
$tmp = Join-Path $env:TEMP "dxdiag_clawd.txt"
Remove-Item $tmp -ErrorAction SilentlyContinue
Start-Process dxdiag -ArgumentList "/t `"$tmp`""
for ($i = 0; $i -lt 60 -and -not (Test-Path $tmp); $i++) { Start-Sleep -Seconds 1 }
Start-Sleep -Seconds 3
if (Test-Path $tmp) {
    Select-String -Path $tmp -Pattern "Driver Model|Модель драйвера|Card name|Имя карты|Feature Levels|Уровни функций" | ForEach-Object { Log ($_.Line.Trim()) }
} else { Log "dxdiag не успел создать файл" }

Log ""
Log "=== Счётчики Windows, связанные с GPU ==="
try {
    $sets = Get-Counter -ListSet * -ErrorAction Stop | Where-Object { $_.CounterSetName -match "GPU|Graphics|графич" }
    if ($sets) { $sets | ForEach-Object { Log ("набор: " + $_.CounterSetName) } } else { Log "наборов счётчиков GPU нет" }
} catch { Log ("ошибка: " + $_.Exception.Message) }

Log ""
Log "=== Загрузка GPU через WMI (первые 10 строк) ==="
try {
    $rows = @(Get-CimInstance -Namespace root\cimv2 -ClassName Win32_PerfFormattedData_GPUPerformanceCounters_GPUEngine -ErrorAction Stop)
    Log ("всего записей: " + $rows.Count)
    $rows | Select-Object -First 10 | ForEach-Object { Log ("  " + $_.Name + " = " + $_.UtilizationPercentage) }
} catch { Log ("класса нет или ошибка: " + $_.Exception.Message) }

$file = Join-Path $PSScriptRoot "gpu-check.txt"
$script:out | Out-File -FilePath $file -Encoding UTF8
Write-Host ""
Write-Host ("Готово. Результат сохранён: " + $file)
Read-Host "Нажми Enter, чтобы закрыть"

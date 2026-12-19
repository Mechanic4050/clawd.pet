
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
#зачем ты здесь лазишь? тебе здесь ничего не нужно, всё есть в настройкахヾ(•ω•`)
$PORT = 8765
$baseDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$settingsPath = Join-Path $baseDir "settings.json"
$startupShortcut = Join-Path ([Environment]::GetFolderPath("Startup")) "start-clawd — ярлык.lnk"
$batPath = Join-Path $baseDir "start-clawd.bat"

$defaultConfig = [ordered]@{
    mascot = "clawd"; pixelSize = 6; animSpeed = 1.0
    cpuEnabled = $true; cpuThreshold = 80
    gpuEnabled = $true; gpuThreshold = 80
    ramEnabled = $true; ramThreshold = 80
    diskEnabled = $true; diskThresholdFreePercent = 15
    bubblesEnabled = $true; alertCooldownSec = 25; pollIntervalSec = 3
    autostart = (Test-Path $startupShortcut); movePromptChance = 5; powerSave = $false
    language = "ru"; newYear = $false; clickReaction = $true
    statsEnabled = $true; statsPosition = "under"; moveIntervalMin = 40
    calcEnabled = $true; calcHotkey = "Ctrl+Alt+C"
}

function Save-Config($cfg) {
    try {
        $obj = [PSCustomObject]@{}
        foreach ($k in $defaultConfig.Keys) { $obj | Add-Member -NotePropertyName $k -NotePropertyValue $cfg[$k] }
        ($obj | ConvertTo-Json -Depth 3) | Out-File -FilePath $settingsPath -Encoding UTF8
        $script:lastSettingsWrite = (Get-Item $settingsPath).LastWriteTime
    } catch { }
}
function Load-Config {
    $cfg = @{}
    foreach ($k in $defaultConfig.Keys) { $cfg[$k] = $defaultConfig[$k] }
    if (Test-Path $settingsPath) {
        try {
            $raw = Get-Content $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($k in $defaultConfig.Keys) {
                if ($null -ne $raw.PSObject.Properties[$k]) { $cfg[$k] = $raw.$k }
            }
        } catch { Save-Config $cfg }
    } else { Save-Config $cfg }
    return $cfg
}
function Set-Autostart($enable) {
    try {
        if ($enable) {
            if (-not (Test-Path $startupShortcut) -and (Test-Path $batPath)) {
                $ws = New-Object -ComObject WScript.Shell
                $sc = $ws.CreateShortcut($startupShortcut)
                $sc.TargetPath = $batPath; $sc.WorkingDirectory = $baseDir; $sc.Save()
            }
        } else {
            Get-ChildItem ([Environment]::GetFolderPath("Startup")) -Filter "*clawd*.lnk" -ErrorAction SilentlyContinue | Remove-Item -Force
        }
    } catch { }
}

$script:L = @{
    ru = @{
        settingsTitle = "Настройки"; appearance = "Внешний вид"; mascot = "Маскот:"; size = "Размер (P):"
        speed = "Скорость анимации:"; language = "Язык:"; newYear = "Новогодний режим (тест)"
        monitoring = "Мониторинг и пороги (%)"; cpu = "CPU (порог %)"; gpu = "GPU (порог %)"; ram = "RAM (порог %)"
        disk = "Диск (мин. свободно %)"; behavior = "Поведение и энергосбережение"
        bubbles = "Показывать речевые облачка"; autostart = "Автозапуск с Windows"; powerSave = "Режим энергосбережения"
        cooldown = "Интервал облачков (сек):"; poll = "Частота опроса (сек):"; movePrompt = "Шанс просьбы перетащить (%):"
        reset = "Сбросить по умолчанию"; done = "Готово"
        statsHeader = "Полоска нагрузки"; statsShow = "Показывать полоску"; statsWhere = "Где показывать:"; posUnder = "Под питомцем"; posWindow = "Отдельное окно"
        playing = "Играем?"; good = "Красава!"; thanks = "Спасибо!"; coding = "Кодим!"
        pokes = "Ай!|Хихи!|Не щекочи!|Что?|Бип!"; pokeAngry = "Хватит тыкать!"; clickReaction = "Реакция на клики"
        calcHeader = "Калькулятор"; calcEnabled = "Режим калькулятора"; calcHotkey = "Горячая клавиша:"; calcTitle = "Калькулятор"
        calcHotkeyTip = "Кликните по полю и нажмите сочетание: Ctrl или Alt + клавиша"
        calcHotkeyBusy = "Это сочетание занято другой программой"; calcHotkeyBad = "Нужны Ctrl или Alt и клавиша"
        calcErrDIV0 = "Деление на ноль"; calcErrSYNTAX = "Ошибка в выражении"; calcErrRANGE = "Слишком большое число"
        calcErrSQRT = "Корень из отрицательного"; calcErrCOMPLEX = "Слишком сложное выражение"
        cpuAlert = "Проц кипит руби компутер!"; critical = "КРИТИЧЕСКАЯ НАГРУЗКА!"
        portBusy = "Порт {0} занят. Возможно, Clawd уже запущен."
    }
    en = @{
        settingsTitle = "Settings"; appearance = "Appearance"; mascot = "Mascot:"; size = "Size:"
        speed = "Animation speed:"; language = "Language:"; newYear = "New Year mode (test)"
        monitoring = "Monitoring and thresholds (%)"; cpu = "CPU (threshold %)"; gpu = "GPU (threshold %)"; ram = "RAM (threshold %)"
        disk = "Disk (min. free %)"; behavior = "Behavior and power saving"
        bubbles = "Show speech bubbles"; autostart = "Start with Windows"; powerSave = "Power saving mode"
        cooldown = "Bubble interval (sec):"; poll = "Polling interval (sec):"; movePrompt = "Chance to ask to be moved (%):"
        reset = "Reset to defaults"; done = "Done"
        statsHeader = "Load bar"; statsShow = "Show load bar"; statsWhere = "Position:"; posUnder = "Under the pet"; posWindow = "Separate window"
        playing = "Gaming?"; good = "Nice one!"; thanks = "Thanks!"; coding = "Coding!"
        pokes = "Ouch!|Hehe!|That tickles!|What?|Beep!"; pokeAngry = "Stop poking me!"; clickReaction = "React to clicks"
        calcHeader = "Calculator"; calcEnabled = "Calculator mode"; calcHotkey = "Hotkey:"; calcTitle = "Calculator"
        calcHotkeyTip = "Click the field and press a combination: Ctrl or Alt + key"
        calcHotkeyBusy = "This combination is used by another app"; calcHotkeyBad = "Needs Ctrl or Alt plus a key"
        calcErrDIV0 = "Division by zero"; calcErrSYNTAX = "Invalid expression"; calcErrRANGE = "Number is too large"
        calcErrSQRT = "Square root of a negative"; calcErrCOMPLEX = "Expression is too complex"
        cpuAlert = "CPU is boiling, turn the computer off!"; critical = "CRITICAL LOAD!"
        portBusy = "Port {0} is busy. Clawd may already be running."
    }
}
function T($k) {
    $lang = [string]$script:cfg.language
    if (-not $script:L.ContainsKey($lang)) { $lang = "ru" }
    return $script:L[$lang][$k]
}

$script:lastSettingsWrite = [DateTime]::MinValue
$script:cfg = Load-Config
$script:P = [int]$script:cfg.pixelSize
$script:MASCOT = [string]$script:cfg.mascot
$orange = [System.Drawing.ColorTranslator]::FromHtml("#D97757")
$crabRed = [System.Drawing.ColorTranslator]::FromHtml("#E04F3E")
$dark = [System.Drawing.ColorTranslator]::FromHtml("#2b1208")
$key = [System.Drawing.Color]::FromArgb(1, 1, 1)

$script:state = "idle"; $script:customMsg = ""; $script:since = [DateTime]::Now
$script:t0 = [DateTime]::Now; $script:dragX = 0; $script:dragY = 0; $script:ox = 0; $script:oy = 0
$script:settingsForm = $null; $script:petHidden = $false
$script:lastPoke = [DateTime]::MinValue; $script:pokeCount = 0; $script:prevState = "idle"; $script:prevMsg = ""; $script:pokeAngry = $false

$form = New-Object System.Windows.Forms.Form
$form.FormBorderStyle = "None"; $form.TopMost = $true; $form.ShowInTaskbar = $false
$form.BackColor = $key; $form.TransparencyKey = $key
$form.Size = New-Object System.Drawing.Size(270, 320); $form.StartPosition = "Manual"
$wa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea
$form.Location = New-Object System.Drawing.Point(($wa.Right - 300), ($wa.Bottom - 330))
$flags = [System.Reflection.BindingFlags]"NonPublic,Instance"
[System.Windows.Forms.Form].GetProperty("DoubleBuffered", $flags).SetValue($form, $true, $null)

# ---------- Полоска нагрузки (CPU / RAM / GPU) ----------
$script:stats = @{ cpu = $null; ram = $null; gpu = $null }
$script:statsFont = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
$script:statsBg = [System.Drawing.ColorTranslator]::FromHtml("#4a2210")
$script:statsLight = [System.Drawing.ColorTranslator]::FromHtml("#F2E6DF")
$script:statsHot = [System.Drawing.ColorTranslator]::FromHtml("#FF6B5A")
$script:statsW = 220; $script:statsH = 26
$script:cbStats = $null

function Draw-StatsIcon($g, $kind, $x, $y, $color) {
    $pen = New-Object System.Drawing.Pen($color, 1)
    $br = New-Object System.Drawing.SolidBrush($color)
    switch ($kind) {
        "cpu" {
            $g.DrawRectangle($pen, $x + 3, $y + 3, 9, 9)
            $g.FillRectangle($br, $x + 6, $y + 6, 4, 4)
            foreach ($o in 5, 8, 10) {
                $g.DrawLine($pen, $x + $o, $y + 1, $x + $o, $y + 3); $g.DrawLine($pen, $x + $o, $y + 12, $x + $o, $y + 14)
                $g.DrawLine($pen, $x + 1, $y + $o, $x + 3, $y + $o); $g.DrawLine($pen, $x + 12, $y + $o, $x + 14, $y + $o)
            }
        }
        "ram" {
            $g.DrawRectangle($pen, $x, $y + 3, 15, 8)
            foreach ($o in 2, 6, 10) { $g.FillRectangle($br, $x + $o, $y + 5, 3, 3) }
            foreach ($o in 2, 5, 8, 11) { $g.FillRectangle($br, $x + $o, $y + 12, 2, 2) }
        }
        "gpu" {
            $g.DrawRectangle($pen, $x, $y + 2, 15, 9)
            $g.DrawEllipse($pen, $x + 7, $y + 4, 5, 5)
            $g.FillRectangle($br, $x + 2, $y + 4, 3, 5)
            $g.FillRectangle($br, $x + 1, $y + 12, 5, 2)
        }
    }
    $pen.Dispose(); $br.Dispose()
}
function Draw-StatsBar($g, $x, $y) {
    $w = $script:statsW; $h = $script:statsH
    $bg = New-Object System.Drawing.SolidBrush($script:statsBg); $g.FillRectangle($bg, $x, $y, $w, $h); $bg.Dispose()
    $bp = New-Object System.Drawing.Pen($orange, 2); $g.DrawRectangle($bp, $x + 1, $y + 1, $w - 2, $h - 2); $bp.Dispose()
    $items = @(
        @("cpu", $script:stats.cpu, [double]$script:cfg.cpuThreshold),
        @("ram", $script:stats.ram, [double]$script:cfg.ramThreshold),
        @("gpu", $script:stats.gpu, [double]$script:cfg.gpuThreshold)
    )
    $i = 0
    foreach ($it in $items) {
        $ix = $x + 10 + $i * 70; $v = $it[1]
        $hot = ($null -ne $v) -and ($v -gt $it[2])
        $col = if ($hot) { $script:statsHot } else { $script:statsLight }
        Draw-StatsIcon $g $it[0] $ix ($y + 5) $col
        $txt = if ($null -eq $v) { "--" } else { "{0}%" -f [int][Math]::Round([double]$v) }
        $tb = New-Object System.Drawing.SolidBrush($col)
        $g.DrawString($txt, $script:statsFont, $tb, [single]($ix + 20), [single]($y + 4)); $tb.Dispose()
        $i++
    }
}

# Отдельное окошко с полоской (закрывается правой кнопкой отдельно от питомца)
$script:statsForm = New-Object System.Windows.Forms.Form
$script:statsForm.FormBorderStyle = "None"; $script:statsForm.TopMost = $true; $script:statsForm.ShowInTaskbar = $false
$script:statsForm.StartPosition = "Manual"; $script:statsForm.BackColor = $script:statsBg
$script:statsForm.Size = New-Object System.Drawing.Size($script:statsW, $script:statsH)
$script:statsForm.Location = New-Object System.Drawing.Point(($wa.Right - 255), ($wa.Bottom - 56))
[System.Windows.Forms.Form].GetProperty("DoubleBuffered", $flags).SetValue($script:statsForm, $true, $null)
$script:statsForm.Region = New-Object System.Drawing.Region((New-Object System.Drawing.Rectangle(0, 0, $script:statsW, $script:statsH)))
$script:sDragging = $false; $script:sStartCursor = [System.Drawing.Point]::Empty; $script:sStartForm = [System.Drawing.Point]::Empty
$script:statsForm.Add_Paint({ param($s, $e); Draw-StatsBar $e.Graphics 0 0 })
$script:statsForm.Add_MouseDown({
    param($s, $e)
    if ($e.Button -eq "Right") {
        $script:cfg["statsEnabled"] = $false; Save-Config $script:cfg
        if ($script:petHidden) { [System.Windows.Forms.Application]::Exit(); return }
        Apply-RuntimeSettings
        try { if ($null -ne $script:cbStats -and -not $script:cbStats.IsDisposed) { $script:cbStats.Checked = $false } } catch { }
    }
    elseif ($e.Button -eq "Middle" -or ($e.Button -eq "Left" -and [System.Windows.Forms.Control]::ModifierKeys -eq "Control")) { Open-SettingsWindow }
    elseif ($e.Button -eq "Left") {
        $script:sDragging = $true
        $script:sStartCursor = [System.Windows.Forms.Cursor]::Position; $script:sStartForm = $s.Location
    }
})
$script:statsForm.Add_MouseMove({
    param($s, $e)
    if ($script:sDragging) {
        $cur = [System.Windows.Forms.Cursor]::Position
        $s.Location = New-Object System.Drawing.Point(($script:sStartForm.X + $cur.X - $script:sStartCursor.X), ($script:sStartForm.Y + $cur.Y - $script:sStartCursor.Y))
    }
})
$script:statsForm.Add_MouseUp({ param($s, $e); if ($e.Button -eq "Left") { $script:sDragging = $false } })


function Open-SettingsWindow {
    if ($null -ne $script:settingsForm -and -not $script:settingsForm.IsDisposed) { $script:settingsForm.Activate(); return }
    $sf = New-Object System.Windows.Forms.Form
    $sf.Text = "Clawd — " + (T "settingsTitle"); $sfWa = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea; $sf.Size = New-Object System.Drawing.Size(370, [Math]::Min(830, $sfWa.Height - 20)); $sf.AutoScroll = $true
    $sf.FormBorderStyle = "FixedDialog"; $sf.MaximizeBox = $false; $sf.MinimizeBox = $false
    $sf.StartPosition = "CenterScreen"; $sf.BackColor = [System.Drawing.Color]::FromArgb(34, 30, 28)
    $sf.ForeColor = [System.Drawing.Color]::White; $sf.Font = New-Object System.Drawing.Font("Segoe UI", 9); $sf.TopMost = $true
    $script:y = 12
    function Add-Header($txt) {
        $lbl = New-Object System.Windows.Forms.Label; $lbl.Text = $txt; $lbl.ForeColor = $orange
        $lbl.Font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
        $lbl.Location = New-Object System.Drawing.Point(14, $script:y); $lbl.AutoSize = $true; $sf.Controls.Add($lbl); $script:y += 22
    }
    function Add-Check($txt, $keyName) {
        $cb = New-Object System.Windows.Forms.CheckBox; $cb.Text = $txt; $cb.Checked = [bool]$script:cfg[$keyName]
        $cb.Tag = $keyName; $cb.Location = New-Object System.Drawing.Point(18, $script:y); $cb.Size = New-Object System.Drawing.Size(210, 22)
        $cb.Add_CheckedChanged({ param($s, $e)
            $k = $s.Tag; $script:cfg[$k] = $s.Checked
            if ($k -eq "autostart") { Set-Autostart $s.Checked }
            Save-Config $script:cfg; Apply-RuntimeSettings; Update-CalcStatusLabel
        })
        if ($keyName -eq "statsEnabled") { $script:cbStats = $cb }; $sf.Controls.Add($cb)
    }
    function Add-Num($x, $min, $max, $step, $dec, $keyName) {
        $num = New-Object System.Windows.Forms.NumericUpDown
        $num.Minimum = $min; $num.Maximum = $max; $num.Increment = $step; $num.DecimalPlaces = $dec
        $num.Value = [decimal]$script:cfg[$keyName]; $num.Tag = @($keyName, $dec)
        $num.Location = New-Object System.Drawing.Point($x, ($script:y - 2)); $num.Size = New-Object System.Drawing.Size(75, 22)
        $num.BackColor = [System.Drawing.Color]::FromArgb(50, 45, 42); $num.ForeColor = [System.Drawing.Color]::White
        $num.Add_ValueChanged({ param($s, $e)
            $k = $s.Tag[0]; $d = $s.Tag[1]
            $script:cfg[$k] = if ($d -eq 0) { [int]$s.Value } else { [double]$s.Value }
            Save-Config $script:cfg; Apply-RuntimeSettings
        })
        $sf.Controls.Add($num)
    }
    Add-Header (T "appearance")
    $lblM = New-Object System.Windows.Forms.Label; $lblM.Text = (T "mascot"); $lblM.Location = New-Object System.Drawing.Point(18, ($script:y+3)); $lblM.AutoSize = $true; $sf.Controls.Add($lblM)
    $cmb = New-Object System.Windows.Forms.ComboBox; $cmb.DropDownStyle = "DropDownList"; $cmb.Items.AddRange(@("clawd", "crab", "spark"))
    $cmb.SelectedItem = [string]$script:cfg.mascot; $cmb.Location = New-Object System.Drawing.Point(150, $script:y); $cmb.Size = New-Object System.Drawing.Size(120, 24)
    $cmb.Add_SelectedIndexChanged({ param($s, $e); $script:cfg["mascot"] = $s.SelectedItem.ToString(); Save-Config $script:cfg; Apply-RuntimeSettings })
    $sf.Controls.Add($cmb); $script:y += 28
    $lblP = New-Object System.Windows.Forms.Label; $lblP.Text = (T "size"); $lblP.Location = New-Object System.Drawing.Point(18, ($script:y+2)); $lblP.AutoSize = $true; $sf.Controls.Add($lblP)
    Add-Num 150 3 20 1 0 "pixelSize"; $script:y += 28
    $lblS = New-Object System.Windows.Forms.Label; $lblS.Text = (T "speed"); $lblS.Location = New-Object System.Drawing.Point(18, ($script:y+2)); $lblS.AutoSize = $true; $sf.Controls.Add($lblS)
    Add-Num 150 0.2 3.0 0.1 1 "animSpeed"; $script:y += 28
    $lblL = New-Object System.Windows.Forms.Label; $lblL.Text = (T "language"); $lblL.Location = New-Object System.Drawing.Point(18, ($script:y+3)); $lblL.AutoSize = $true; $sf.Controls.Add($lblL)
    $cmbL = New-Object System.Windows.Forms.ComboBox; $cmbL.DropDownStyle = "DropDownList"; $cmbL.Items.AddRange(@("Русский", "English"))
    $cmbL.SelectedIndex = $(if ([string]$script:cfg.language -eq "en") { 1 } else { 0 })
    $cmbL.Location = New-Object System.Drawing.Point(150, $script:y); $cmbL.Size = New-Object System.Drawing.Size(120, 24)
    $cmbL.Add_SelectedIndexChanged({ param($s, $e)
        $script:cfg["language"] = $(if ($s.SelectedIndex -eq 1) { "en" } else { "ru" })
        Save-Config $script:cfg; Apply-RuntimeSettings
        $f = $s.FindForm()
        $sb = { $f.Close(); Open-SettingsWindow }.GetNewClosure()
        $f.BeginInvoke([System.Action]$sb) | Out-Null
    })
    $sf.Controls.Add($cmbL); $script:y += 28
    Add-Check (T "newYear") "newYear"; $script:y += 32
    Add-Header (T "monitoring")
    Add-Check (T "cpu") "cpuEnabled"; Add-Num 240 50 99 5 0 "cpuThreshold"; $script:y += 26
    Add-Check (T "gpu") "gpuEnabled"; Add-Num 240 50 99 5 0 "gpuThreshold"; $script:y += 26
    Add-Check (T "ram") "ramEnabled"; Add-Num 240 50 99 5 0 "ramThreshold"; $script:y += 26
    Add-Check (T "disk") "diskEnabled"; Add-Num 240 2 50 1 0 "diskThresholdFreePercent"; $script:y += 32
    Add-Header (T "statsHeader")
    Add-Check (T "statsShow") "statsEnabled"; $script:y += 26
    $lblSp = New-Object System.Windows.Forms.Label; $lblSp.Text = (T "statsWhere"); $lblSp.Location = New-Object System.Drawing.Point(18, ($script:y+3)); $lblSp.AutoSize = $true; $sf.Controls.Add($lblSp)
    $cmbS = New-Object System.Windows.Forms.ComboBox; $cmbS.DropDownStyle = "DropDownList"; $cmbS.Items.AddRange(@((T "posUnder"), (T "posWindow")))
    $cmbS.SelectedIndex = if ([string]$script:cfg.statsPosition -eq "window") { 1 } else { 0 }
    $cmbS.Location = New-Object System.Drawing.Point(150, $script:y); $cmbS.Size = New-Object System.Drawing.Size(160, 24)
    $cmbS.Add_SelectedIndexChanged({ param($s, $e); $script:cfg["statsPosition"] = if ($s.SelectedIndex -eq 1) { "window" } else { "under" }; Save-Config $script:cfg; Apply-RuntimeSettings })
    $sf.Controls.Add($cmbS); $script:y += 32
    Add-Header (T "behavior")
    Add-Check (T "bubbles") "bubblesEnabled"; $script:y += 25
    Add-Check (T "clickReaction") "clickReaction"; $script:y += 25
    Add-Check (T "autostart") "autostart"; $script:y += 25
    Add-Check (T "powerSave") "powerSave"; $script:y += 28
    $lblI = New-Object System.Windows.Forms.Label; $lblI.Text = (T "cooldown"); $lblI.Location = New-Object System.Drawing.Point(18, ($script:y+2)); $lblI.AutoSize = $true; $sf.Controls.Add($lblI)
    Add-Num 240 5 300 5 0 "alertCooldownSec"; $script:y += 26
    $lblPoll = New-Object System.Windows.Forms.Label; $lblPoll.Text = (T "poll"); $lblPoll.Location = New-Object System.Drawing.Point(18, ($script:y+2)); $lblPoll.AutoSize = $true; $sf.Controls.Add($lblPoll)
    Add-Num 240 1 60 1 0 "pollIntervalSec"; $script:y += 26
    $lblMv = New-Object System.Windows.Forms.Label; $lblMv.Text = (T "movePrompt"); $lblMv.Location = New-Object System.Drawing.Point(18, ($script:y+2)); $lblMv.AutoSize = $true; $sf.Controls.Add($lblMv)
    Add-Num 240 0 100 5 0 "movePromptChance"; $script:y += 36
    Add-Header (T "calcHeader")
    Add-Check (T "calcEnabled") "calcEnabled"; $script:y += 26
    $lblHk = New-Object System.Windows.Forms.Label; $lblHk.Text = (T "calcHotkey"); $lblHk.Location = New-Object System.Drawing.Point(18, ($script:y+3)); $lblHk.AutoSize = $true; $sf.Controls.Add($lblHk)
    $tbHk = New-Object System.Windows.Forms.TextBox; $tbHk.ReadOnly = $true; $tbHk.Text = [string]$script:cfg.calcHotkey; $tbHk.BorderStyle = "FixedSingle"
    $tbHk.BackColor = [System.Drawing.Color]::FromArgb(50, 45, 42); $tbHk.ForeColor = [System.Drawing.Color]::White
    $tbHk.Location = New-Object System.Drawing.Point(150, $script:y); $tbHk.Size = New-Object System.Drawing.Size(160, 24)
    $tbHk.Add_KeyDown({ param($s, $e)
        $e.Handled = $true; $e.SuppressKeyPress = $true
        $name = $e.KeyCode.ToString()
        if (@("ControlKey", "ShiftKey", "Menu", "LWin", "RWin", "None", "Tab", "Escape") -contains $name) { return }
        if (-not ($e.Control -or $e.Alt)) { $script:lblCalcStatus.Text = (T "calcHotkeyBad"); return }
        if ($name -match '^D([0-9])$') { $name = $Matches[1] }
        $mods = @(); if ($e.Control) { $mods += "Ctrl" }; if ($e.Alt) { $mods += "Alt" }; if ($e.Shift) { $mods += "Shift" }
        $str = (($mods + $name) -join "+")
        if ($null -eq (ConvertFrom-Hotkey $str)) { $script:lblCalcStatus.Text = (T "calcHotkeyBad"); return }
        $s.Text = $str; $script:cfg["calcHotkey"] = $str; Save-Config $script:cfg; Apply-RuntimeSettings; Update-CalcStatusLabel
    })
    $ttHk = New-Object System.Windows.Forms.ToolTip; $ttHk.SetToolTip($tbHk, (T "calcHotkeyTip"))
    $sf.Controls.Add($tbHk); $script:y += 26
    $script:lblCalcStatus = New-Object System.Windows.Forms.Label; $script:lblCalcStatus.ForeColor = $script:statsHot; $script:lblCalcStatus.AutoSize = $true
    $script:lblCalcStatus.Location = New-Object System.Drawing.Point(18, $script:y); $sf.Controls.Add($script:lblCalcStatus); Update-CalcStatusLabel; $script:y += 26
    $btnReset = New-Object System.Windows.Forms.Button; $btnReset.Text = (T "reset"); $btnReset.Location = New-Object System.Drawing.Point(18, $script:y)
    $btnReset.Size = New-Object System.Drawing.Size(170, 30); $btnReset.BackColor = [System.Drawing.Color]::FromArgb(70, 40, 35); $btnReset.FlatStyle = "Flat"
    $btnReset.Add_Click({
        foreach ($k in $defaultConfig.Keys) { $script:cfg[$k] = $defaultConfig[$k] }
        Save-Config $script:cfg; Set-Autostart $script:cfg.autostart; Apply-RuntimeSettings; $sf.Close(); Open-SettingsWindow
    })
    $sf.Controls.Add($btnReset)
    $btnClose = New-Object System.Windows.Forms.Button; $btnClose.Text = (T "done"); $btnClose.Location = New-Object System.Drawing.Point(240, $script:y)
    $btnClose.Size = New-Object System.Drawing.Size(95, 30); $btnClose.BackColor = $orange; $btnClose.FlatStyle = "Flat"
    $btnClose.Add_Click({ $sf.Close() }); $sf.Controls.Add($btnClose)
    $script:settingsForm = $sf; $sf.Show()
}
$script:isDragging = $false
$script:startCursor = [System.Drawing.Point]::Empty
$script:startForm = [System.Drawing.Point]::Empty
$form.Add_MouseDown({
    param($s, $e)
    if ($e.Button -eq "Right") {
        # счётчик отдельным окном: прячем только питомца, счётчик остаётся жить; иначе выходим совсем
        if ([bool]$script:cfg.statsEnabled -and [string]$script:cfg.statsPosition -eq "window") {
            if (-not $script:statsForm.Visible) { $script:statsForm.Show() }
            $script:petHidden = $true; $s.Hide()
        } else { [System.Windows.Forms.Application]::Exit() }
    }
    elseif ($e.Button -eq "Middle" -or ($e.Button -eq "Left" -and [System.Windows.Forms.Control]::ModifierKeys -eq "Control")) { Open-SettingsWindow }
    elseif ($e.Button -eq "Left") {
        $script:isDragging = $true
        $script:startCursor = [System.Windows.Forms.Cursor]::Position
        $script:startForm = $s.Location
    }
})
$form.Add_MouseMove({
    param($s, $e)
    if ($script:isDragging) {
        $cur = [System.Windows.Forms.Cursor]::Position
        $nx = $script:startForm.X + ($cur.X - $script:startCursor.X)
        $ny = $script:startForm.Y + ($cur.Y - $script:startCursor.Y)
        $scr = [System.Windows.Forms.Screen]::FromControl($s).WorkingArea
        $nx = [Math]::Max($scr.Left - 80, [Math]::Min($scr.Right - 100, $nx))
        $ny = [Math]::Max($scr.Top - 80, [Math]::Min($scr.Bottom - 100, $ny))
        $s.Location = New-Object System.Drawing.Point($nx, $ny)
    }
})
$form.Add_MouseUp({
    param($s, $e)
    if ($e.Button -eq "Left") {
        if ($script:isDragging) {
            $cur = [System.Windows.Forms.Cursor]::Position
            $moved = [Math]::Abs($cur.X - $script:startCursor.X) + [Math]::Abs($cur.Y - $script:startCursor.Y)
            if ($moved -gt 25) { $script:state = "done"; $script:since = [DateTime]::Now; $script:customMsg = (T "thanks") }
            elseif ($e.Y -lt 285) { Start-Poke }
        }
        $script:isDragging = $false
    }
})
function Px($g, $c, $r, $color) { $b = New-Object System.Drawing.SolidBrush($color); $g.FillRectangle($b, $script:ox + $c * $script:P, $script:oy + $r * $script:P, $script:P, $script:P); $b.Dispose() }
function Draw-Bubble($g, $text) {
    if (-not $script:cfg.bubblesEnabled -or [string]::IsNullOrWhiteSpace($text)) { return }
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(51, 51, 51), 2)
    $g.FillRectangle([System.Drawing.Brushes]::White, 10, 6, 250, 62); $g.DrawRectangle($pen, 10, 6, 250, 62)
    $tail = [System.Drawing.Point[]]@((New-Object System.Drawing.Point(120, 68)), (New-Object System.Drawing.Point(140, 68)), (New-Object System.Drawing.Point(132, 84)))
    $g.FillPolygon([System.Drawing.Brushes]::White, $tail); $g.DrawLine($pen, 120, 68, 132, 84); $g.DrawLine($pen, 140, 68, 132, 84)
    $font = New-Object System.Drawing.Font("Segoe UI", 9.5, [System.Drawing.FontStyle]::Bold)
    $fmt = New-Object System.Drawing.StringFormat; $fmt.Alignment = "Center"; $fmt.LineAlignment = "Center"
    $g.DrawString($text, $font, [System.Drawing.Brushes]::Black, (New-Object System.Drawing.RectangleF(14, 8, 242, 58)), $fmt)
    $pen.Dispose(); $font.Dispose(); $fmt.Dispose()
}
function Start-Poke {
    if (-not [bool]$script:cfg.clickReaction) { return }
    if (@("idle", "working", "coding", "done", "poke") -notcontains $script:state) { return }
    $now = [DateTime]::Now
    if (($now - $script:lastPoke).TotalSeconds -lt 1.5) { $script:pokeCount++ } else { $script:pokeCount = 1 }
    $script:lastPoke = $now
    if ($script:state -ne "poke") { $script:prevState = $script:state; $script:prevMsg = $script:customMsg }
    $script:pokeAngry = ($script:pokeCount -ge 5)
    if ($script:pokeAngry) { $script:pokeCount = 0; $script:customMsg = (T "pokeAngry") }
    else { $arr = (T "pokes") -split "\|"; $script:customMsg = $arr[(Get-Random -Maximum $arr.Count)] }
    $script:state = "poke"; $script:since = $now
}
function Draw-Clawd($g, $t, $b, $dx, $eyes, $armsUp, $walk, $isCrab) {
    $bodyColor = if ($isCrab) { $crabRed } else { $orange }
    $script:ox = [int]((270 - 13 * $script:P) / 2) + $dx; $script:oy = 135 + $b
    for ($r = 0; $r -lt 7; $r++) { for ($c = 2; $c -le 10; $c++) { Px $g $c $r $bodyColor } }
    if ($isCrab) {
        $cl = if ($armsUp) { 1 } else { 3 }
        Px $g 0 $cl $bodyColor; Px $g 1 ($cl+1) $bodyColor; Px $g 0 ($cl-1) $bodyColor
        Px $g 12 $cl $bodyColor; Px $g 11 ($cl+1) $bodyColor; Px $g 12 ($cl-1) $bodyColor
    } else {
        $ar = if ($armsUp) { 2 } else { 4 }
        foreach ($c in 0, 1, 11, 12) { Px $g $c $ar $bodyColor }
    }
    $i = 0; foreach ($c in 3, 5, 7, 9) { Px $g $c 7 $bodyColor; if ($walk -and ((([int]($t * 8)) + $i) % 2 -eq 0)) { Px $g $c 8 $bodyColor }; $i++ }
    foreach ($c in 4, 8) {
        switch ($eyes) {
            "open"  { Px $g $c 2 $dark; Px $g $c 3 $dark }
            "blink" { Px $g $c 3 $dark }
            "wide"  { Px $g $c 1 $dark; Px $g $c 2 $dark; Px $g $c 3 $dark }
            "happy" { Px $g $c 2 $dark; Px $g ($c - 1) 3 $dark; Px $g ($c + 1) 3 $dark }
        }
    }
}
function Draw-Spark($g, $t, $b, $eyes, $rot, $pulse) {
    $g.SmoothingMode = "AntiAlias"; $cx = 135; $cy = 185 + $b; $scale = $script:P / 6.0
    $len = 82, 54, 72, 50, 86, 58, 70, 52, 78, 48, 68, 60
    $jit = 0.00, 0.06, -0.05, 0.07, 0.00, -0.06, 0.05, -0.04, 0.06, 0.00, -0.07, 0.04
    $ob = New-Object System.Drawing.SolidBrush($orange)
    for ($i = 0; $i -lt 12; $i++) {
        $a = $rot + $jit[$i] + $i * 2 * [Math]::PI / 12; $L = $len[$i] * $pulse * $scale
        $dx = [Math]::Cos($a); $dy = [Math]::Sin($a); $px = -$dy; $py = $dx; $w = 11 * $scale
        $pts = [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF([float]($cx + $px * 6 * $scale), [float]($cy + $py * 6 * $scale))),
            (New-Object System.Drawing.PointF([float]($cx + $dx * $L * 0.42 + $px * $w), [float]($cy + $dy * $L * 0.42 + $py * $w))),
            (New-Object System.Drawing.PointF([float]($cx + $dx * $L), [float]($cy + $dy * $L))),
            (New-Object System.Drawing.PointF([float]($cx + $dx * $L * 0.42 - $px * $w), [float]($cy + $dy * $L * 0.42 - $py * $w))),
            (New-Object System.Drawing.PointF([float]($cx - $px * 6 * $scale), [float]($cy - $py * 6 * $scale))))
        $g.FillPolygon($ob, $pts)
    }
    $rC = 22 * $scale; $g.FillEllipse($ob, [float]($cx - $rC), [float]($cy - $rC), [float]($rC * 2), [float]($rC * 2))
    $db = New-Object System.Drawing.SolidBrush($dark); $dp = New-Object System.Drawing.Pen($dark, [float](3 * $scale))
    foreach ($sgn in -1, 1) {
        $ex = $cx + $sgn * 9 * $scale; $ey = $cy - 2 * $scale
        switch ($eyes) {
            "open"  { $g.FillEllipse($db, [float]($ex - 4*$scale), [float]($ey - 7*$scale), [float](8*$scale), [float](14*$scale)) }
            "blink" { $g.DrawLine($dp, [float]($ex - 5*$scale), [float]$ey, [float]($ex + 5*$scale), [float]$ey) }
            "happy" { $g.DrawArc($dp, [float]($ex - 6*$scale), [float]($ey - 4*$scale), [float](12*$scale), [float](12*$scale), 180, 180) }
            "wide"  { $g.FillEllipse([System.Drawing.Brushes]::White, [float]($ex - 6*$scale), [float]($ey - 9*$scale), [float](12*$scale), [float](18*$scale)); $g.FillEllipse($db, [float]($ex - 2.5*$scale), [float]($ey - 3*$scale), [float](5*$scale), [float](7*$scale)) }
        }
    }
    $g.SmoothingMode = "None"; $ob.Dispose(); $db.Dispose(); $dp.Dispose()
}


function Draw-Hat($g, $b) {
    $white = [System.Drawing.Color]::White
    if ($script:MASCOT -eq "spark") {
        $s = $script:P / 6.0; $cx = 135; $cy = 185 + $b
        $g.SmoothingMode = "AntiAlias"
        $rb = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml("#D32F2F")); $wb = New-Object System.Drawing.SolidBrush($white)
        $pts = [System.Drawing.PointF[]]@(
            (New-Object System.Drawing.PointF([float]($cx - 20 * $s), [float]($cy - 16 * $s))),
            (New-Object System.Drawing.PointF([float]($cx + 22 * $s), [float]($cy - 16 * $s))),
            (New-Object System.Drawing.PointF([float]($cx + 14 * $s), [float]($cy - 50 * $s))))
        $g.FillPolygon($rb, $pts)
        $g.FillEllipse($wb, [float]($cx - 25 * $s), [float]($cy - 23 * $s), [float](52 * $s), [float](12 * $s))
        $g.FillEllipse($wb, [float]($cx + 8 * $s), [float]($cy - 58 * $s), [float](14 * $s), [float](14 * $s))
        $g.SmoothingMode = "None"; $rb.Dispose(); $wb.Dispose()
    } else {
        $hat = if ($script:MASCOT -eq "crab") { [System.Drawing.ColorTranslator]::FromHtml("#2E9E4F") } else { [System.Drawing.ColorTranslator]::FromHtml("#D32F2F") }
        for ($c = 2; $c -le 10; $c++) { Px $g $c 0 $white }
        for ($c = 3; $c -le 9; $c++) { Px $g $c -1 $hat }
        for ($c = 4; $c -le 8; $c++) { Px $g $c -2 $hat }
        for ($c = 5; $c -le 7; $c++) { Px $g $c -3 $hat }
        Px $g 6 -4 $white; Px $g 7 -4 $white
    }
}
function Draw-Glasses($g, $b) {
    $frame = [System.Drawing.ColorTranslator]::FromHtml("#F5F5F5")
    if ($script:MASCOT -eq "spark") {
        $s = $script:P / 6.0; $cx = 135; $cy = 185 + $b
        $g.SmoothingMode = "AntiAlias"
        $pen = New-Object System.Drawing.Pen($frame, [float](2.5 * $s))
        foreach ($sgn in -1, 1) {
            $ex = $cx + $sgn * 9 * $s; $ey = $cy - 2 * $s
            $g.DrawEllipse($pen, [float]($ex - 8 * $s), [float]($ey - 10 * $s), [float](16 * $s), [float](20 * $s))
        }
        $g.SmoothingMode = "None"; $pen.Dispose()
    } else {
        # Очки Thug Life: # чёрный, W белый блик, . пусто
        $rows = @(
            "###########",
            "#WW##.##WW#",
            ".###...###.",
            "..........."
        )
        for ($r = 0; $r -lt $rows.Count; $r++) {
            for ($c = 0; $c -lt $rows[$r].Length; $c++) {
                $ch = $rows[$r].Substring($c, 1)
                if ($ch -eq '#') { Px $g (1 + $c) (1 + $r) ([System.Drawing.Color]::Black) }
                elseif ($ch -ceq 'W') { Px $g (1 + $c) (1 + $r) ([System.Drawing.Color]::White) }
            }
        }
    }
}
function Draw-Snow($g, $t) {
    for ($i = 0; $i -lt 16; $i++) {
        $x = (($i * 47) % 262) + 4 * [Math]::Sin($t * 1.5 + $i)
        $y = (($t * (14 + ($i % 4) * 5)) + $i * 61) % 290
        $sz = 2 + ($i % 3)
        $g.FillRectangle([System.Drawing.Brushes]::White, [float]$x, [float]$y, [float]$sz, [float]$sz)
    }
}

function Draw-Mascot($g, $t, $b, $dx, $eyes, $armsUp, $walk) {
    if ($script:MASCOT -eq "spark") {
        $rot = 0.0; $pulse = 1.0
        switch ($script:state) {
            "idle" { $rot = $t * 0.15; $pulse = 1 + 0.03 * [Math]::Sin($t * 2) }
            "working" { $rot = $t * 1.6; $pulse = 1 + 0.06 * [Math]::Sin($t * 8) }
            "attention" { $rot = [Math]::Sin($t * 7) * 0.2 }
            "critical" { $rot = $t * 4.5; $pulse = 1 + 0.14 * [Math]::Sin($t * 16) }
            "done" { $rot = $t * 3; $pulse = 1.08 }
            "coding" { $rot = $t * 0.8; $pulse = 1 + 0.03 * [Math]::Sin($t * 6) }
            "poke" { $rot = $t * 3; $pulse = 1 + 0.1 * [Math]::Sin($t * 16) }
        }
        Draw-Spark $g $t $b $eyes $rot $pulse
    } else { Draw-Clawd $g $t $b $dx $eyes $armsUp $walk ($script:MASCOT -eq "crab") }
    if ($script:state -eq "coding" -or ($script:state -eq "poke" -and $script:prevState -eq "coding")) { Draw-Glasses $g $b }
    if ($script:cfg.newYear) { Draw-Hat $g $b }
}

$form.Add_Paint({
    param($s, $e); $g = $e.Graphics
    $spd = [double]$script:cfg.animSpeed; if ($script:cfg.powerSave) { $spd *= 0.5 }
    $t = ([DateTime]::Now - $script:t0).TotalSeconds * $spd
    if ($script:cfg.newYear) { Draw-Snow $g $t }
    switch ($script:state) {
        "idle" {
            $blink = ((([int]($t * 2)) % 5) -eq 0) -and ((($t * 2) % 1) -lt 0.25)
            $b = if ([Math]::Sin($t * 2) -gt 0) { -7 } else { 0 }
            Draw-Mascot $g $t $b 0 $(if ($blink) { "blink" } else { "open" }) $false $false
            if ($script:customMsg) { Draw-Bubble $g $script:customMsg }
        }
        "working" {
            Draw-Mascot $g $t 0 ([int](3 * [Math]::Sin($t * 14))) "open" $false $true
            Draw-Bubble $g $(if ($script:customMsg) { $script:customMsg } else { (T "playing") + ("." * (([int]($t * 3)) % 4)) })
        }
        "attention" {
            Draw-Mascot $g $t (-[Math]::Abs([int](14 * [Math]::Sin($t * 7)))) 0 "wide" $true $false
            Draw-Bubble $g $(if ($script:customMsg) { $script:customMsg } else { (T "cpuAlert") })
        }
        "critical" {
            Draw-Mascot $g $t (-[Math]::Abs([int](22 * [Math]::Sin($t * 14)))) ([int](8 * [Math]::Sin($t * 24))) "wide" $true $true
            Draw-Bubble $g $(if ($script:customMsg) { $script:customMsg } else { (T "critical") })
        }
        "coding" {
            $b = if ([Math]::Sin($t * 6) -gt 0) { -3 } else { 0 }
            Draw-Mascot $g $t $b 0 "open" ((([int]($t * 6)) % 2) -eq 0) $false
            Draw-Bubble $g $(if ($script:customMsg) { $script:customMsg } else { (T "coding") })
        }
        "poke" {
            $el = ([DateTime]::Now - $script:since).TotalSeconds
            if ($script:pokeAngry) { Draw-Mascot $g $t 0 ([int](5 * [Math]::Sin($el * 30))) "wide" $true $true }
            else { Draw-Mascot $g $t (-[int](16 * [Math]::Abs([Math]::Sin($el * 8)))) 0 "happy" $true $false }
            Draw-Bubble $g $script:customMsg
        }
        "done" {
            Draw-Mascot $g $t (-[Math]::Abs([int](18 * [Math]::Sin($t * 6)))) 0 "happy" $true $false
            Draw-Bubble $g $(if ($script:customMsg) { $script:customMsg } else { (T "good") })
        }
    }
})

$form.Add_Paint({
    param($s, $e)
    if ([bool]$script:cfg.statsEnabled -and [string]$script:cfg.statsPosition -ne "window") { Draw-StatsBar $e.Graphics 25 292 }
})

# ---------- Режим калькулятора ----------
$script:calcForm = $null; $script:calcExpr = $null; $script:calcRes = $null; $script:calcLast = ""
$script:calcFontRes = $null; $script:calcFontErr = $null; $script:lblCalcStatus = $null
$script:calcHk = $null; $script:calcHkKey = $null; $script:calcHotkeyStatus = ""
$script:calcTok = $null; $script:calcPos = 0; $script:calcDepth = 0

# Безопасный разбор: собственный токенайзер и рекурсивный спуск, без Invoke-Expression.
# Допустимы только числа, + - * / ^ % ( ), знак корня и слово sqrt. Всё остальное это ошибка ввода.
function Read-CalcTokens($s) {
    $toks = New-Object System.Collections.ArrayList
    $i = 0; $n = $s.Length
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    while ($i -lt $n) {
        $ch = $s[$i]
        if ([char]::IsWhiteSpace($ch)) { $i++; continue }
        $m = [regex]::Match($s.Substring($i), '^(?:[0-9]+(?:[.,][0-9]*)?|[.,][0-9]+)')
        if ($m.Success) {
            $v = [double]::Parse($m.Value.Replace(",", "."), [System.Globalization.NumberStyles]::Float, $inv)
            [void]$toks.Add(@{ t = "num"; v = $v }); $i += $m.Length; continue
        }
        if ($s.Substring($i).StartsWith("sqrt", [System.StringComparison]::OrdinalIgnoreCase)) { [void]$toks.Add(@{ t = "sqrt" }); $i += 4; continue }
        switch ([int]$ch) {
            43     { [void]$toks.Add(@{ t = "op"; v = "+" }) }
            45     { [void]$toks.Add(@{ t = "op"; v = "-" }) }
            0x2212 { [void]$toks.Add(@{ t = "op"; v = "-" }) }
            42     { [void]$toks.Add(@{ t = "op"; v = "*" }) }
            0xD7   { [void]$toks.Add(@{ t = "op"; v = "*" }) }
            47     { [void]$toks.Add(@{ t = "op"; v = "/" }) }
            0xF7   { [void]$toks.Add(@{ t = "op"; v = "/" }) }
            94     { [void]$toks.Add(@{ t = "op"; v = "^" }) }
            37     { [void]$toks.Add(@{ t = "op"; v = "%" }) }
            40     { [void]$toks.Add(@{ t = "(" }) }
            41     { [void]$toks.Add(@{ t = ")" }) }
            0x221A { [void]$toks.Add(@{ t = "sqrt" }) }
            default { throw "CALC:SYNTAX" }
        }
        $i++
    }
    return ,$toks
}
function Peek-CalcTok {
    if ($script:calcPos -lt $script:calcTok.Count) { return $script:calcTok[$script:calcPos] }
    return $null
}
function Enter-CalcDepth {
    $script:calcDepth++
    if ($script:calcDepth -gt 90) { throw "CALC:COMPLEX" }
}
# выражение: сложение и вычитание; "200 + 10%" означает 200 + 10% от 200
function Parse-CalcExpr {
    Enter-CalcDepth
    $left = (Parse-CalcTerm).v
    while ($true) {
        $tk = Peek-CalcTok
        if ($null -eq $tk -or $tk.t -ne "op" -or ($tk.v -ne "+" -and $tk.v -ne "-")) { break }
        $script:calcPos++
        $r = Parse-CalcTerm
        $rv = if ($r.pct) { $left * $r.v } else { $r.v }
        if ($tk.v -eq "+") { $left = $left + $rv } else { $left = $left - $rv }
    }
    $script:calcDepth--
    return $left
}
function Parse-CalcTerm {
    $a = Parse-CalcUnary
    while ($true) {
        $tk = Peek-CalcTok
        if ($null -eq $tk -or $tk.t -ne "op" -or ($tk.v -ne "*" -and $tk.v -ne "/")) { break }
        $script:calcPos++
        $b = Parse-CalcUnary
        if ($tk.v -eq "*") { $a = @{ v = ($a.v * $b.v); pct = $false } }
        else {
            if ($b.v -eq 0) { throw "CALC:DIV0" }
            $a = @{ v = ($a.v / $b.v); pct = $false }
        }
    }
    return $a
}
function Parse-CalcUnary {
    Enter-CalcDepth
    $tk = Peek-CalcTok
    if ($null -ne $tk -and $tk.t -eq "op" -and ($tk.v -eq "-" -or $tk.v -eq "+")) {
        $script:calcPos++
        $x = Parse-CalcUnary
        $res = if ($tk.v -eq "-") { @{ v = (-$x.v); pct = $x.pct } } else { $x }
    } else { $res = Parse-CalcPower }
    $script:calcDepth--
    return $res
}
function Parse-CalcPower {
    $b = Parse-CalcPostfix
    $tk = Peek-CalcTok
    if ($null -ne $tk -and $tk.t -eq "op" -and $tk.v -eq "^") {
        $script:calcPos++
        $e = Parse-CalcUnary
        if ($b.v -eq 0 -and $e.v -lt 0) { throw "CALC:DIV0" }
        $p = [Math]::Pow($b.v, $e.v)
        if ([double]::IsNaN($p) -or [double]::IsInfinity($p)) { throw "CALC:RANGE" }
        return @{ v = $p; pct = $false }
    }
    return $b
}
function Parse-CalcPostfix {
    $v = Parse-CalcPrimary; $pct = $false
    while ($true) {
        $tk = Peek-CalcTok
        if ($null -eq $tk -or $tk.t -ne "op" -or $tk.v -ne "%") { break }
        $script:calcPos++; $v = $v / 100; $pct = $true
    }
    return @{ v = $v; pct = $pct }
}
function Parse-CalcPrimary {
    Enter-CalcDepth
    $tk = Peek-CalcTok
    if ($null -eq $tk) { throw "CALC:SYNTAX" }
    $script:calcPos++
    switch ($tk.t) {
        "num" { $v = $tk.v }
        "(" {
            $v = Parse-CalcExpr
            $c = Peek-CalcTok
            if ($null -eq $c -or $c.t -ne ")") { throw "CALC:SYNTAX" }
            $script:calcPos++
        }
        "sqrt" {
            $a = Parse-CalcPrimary
            if ($a -lt 0) { throw "CALC:SQRT" }
            $v = [Math]::Sqrt($a)
        }
        default { throw "CALC:SYNTAX" }
    }
    $script:calcDepth--
    return $v
}
function Get-CalcValue($text) {
    try {
        if ($text.Length -gt 200) { throw "CALC:COMPLEX" }
        $script:calcTok = Read-CalcTokens $text; $script:calcPos = 0; $script:calcDepth = 0
        if ($script:calcTok.Count -eq 0) { throw "CALC:SYNTAX" }
        $v = Parse-CalcExpr
        if ($script:calcPos -lt $script:calcTok.Count) { throw "CALC:SYNTAX" }
        if ([double]::IsNaN($v) -or [double]::IsInfinity($v)) { throw "CALC:RANGE" }
        return @{ ok = $true; value = $v; err = "" }
    } catch {
        $m = [string]$_.Exception.Message
        $code = if ($m -like "CALC:*") { $m.Substring(5) } else { "SYNTAX" }
        return @{ ok = $false; value = 0.0; err = $code }
    }
}
function Format-CalcValue($v) {
    $inv = [System.Globalization.CultureInfo]::InvariantCulture
    $r = [double]::Parse($v.ToString("G12", $inv), $inv)
    if ($r -eq 0) { return "0" }
    if ([Math]::Abs($r) -ge 1e15 -or [Math]::Abs($r) -lt 1e-9) { return $r.ToString("G12", $inv) }
    return $r.ToString("0.############", $inv)
}

function Show-CalcResult($text, $isErr) {
    if ($isErr) { $script:calcRes.Font = $script:calcFontErr; $script:calcRes.ForeColor = $script:statsHot }
    else { $script:calcRes.Font = $script:calcFontRes; $script:calcRes.ForeColor = $orange }
    $script:calcRes.Text = $text
}
function Update-CalcPreview {
    $txt = $script:calcExpr.Text
    if ([string]::IsNullOrWhiteSpace($txt)) { Show-CalcResult "" $false; return }
    $r = Get-CalcValue $txt
    Show-CalcResult $(if ($r.ok) { Format-CalcValue $r.value } else { "" }) $false
}
function Invoke-CalcEnter {
    $txt = $script:calcExpr.Text
    if ([string]::IsNullOrWhiteSpace($txt)) { return }
    $r = Get-CalcValue $txt
    if (-not $r.ok) { Show-CalcResult (T ("calcErr" + $r.err)) $true; return }
    $res = Format-CalcValue $r.value
    if ($script:calcLast -eq $txt) {
        # второй Enter подряд: результат становится новым выражением (TextChanged сбросит calcLast)
        $script:calcExpr.Text = $res; $script:calcExpr.SelectionStart = $res.Length
    } else { Show-CalcResult $res $false; $script:calcLast = $txt }
}
function Invoke-CalcButton($v) {
    $tb = $script:calcExpr
    switch -exact ($v) {
        "C" { $tb.Text = "" }
        "BS" {
            if ($tb.SelectionLength -gt 0) { $tb.SelectedText = "" }
            elseif ($tb.SelectionStart -gt 0) { $i = $tb.SelectionStart; $tb.Text = $tb.Text.Remove($i - 1, 1); $tb.SelectionStart = $i - 1 }
        }
        "=" { Invoke-CalcEnter }
        default { $tb.SelectedText = $v }
    }
    [void]$tb.Focus()
}
function Open-CalcWindow {
    if (-not [bool]$script:cfg.calcEnabled) { return }
    if ($null -ne $script:calcForm -and -not $script:calcForm.IsDisposed) { $script:calcForm.Activate(); [void]$script:calcExpr.Focus(); return }
    $white = [System.Drawing.Color]::White
    $cf = New-Object System.Windows.Forms.Form
    $cf.Text = "Clawd — " + (T "calcTitle"); $cf.ClientSize = New-Object System.Drawing.Size(268, 392)
    $cf.FormBorderStyle = "FixedToolWindow"; $cf.StartPosition = "CenterScreen"; $cf.TopMost = $true; $cf.KeyPreview = $true
    $cf.BackColor = [System.Drawing.Color]::FromArgb(34, 30, 28); $cf.ForeColor = $white; $cf.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $script:calcFontRes = New-Object System.Drawing.Font("Segoe UI", 15, [System.Drawing.FontStyle]::Bold)
    $script:calcFontErr = New-Object System.Drawing.Font("Segoe UI", 10, [System.Drawing.FontStyle]::Bold)
    $tbE = New-Object System.Windows.Forms.TextBox
    $tbE.Font = New-Object System.Drawing.Font("Segoe UI", 14); $tbE.TextAlign = "Right"; $tbE.BorderStyle = "FixedSingle"; $tbE.MaxLength = 200
    $tbE.BackColor = [System.Drawing.Color]::FromArgb(52, 46, 43); $tbE.ForeColor = $white
    $tbE.Location = New-Object System.Drawing.Point(12, 12); $tbE.Size = New-Object System.Drawing.Size(244, 34)
    $tbE.Add_TextChanged({ $script:calcLast = ""; Update-CalcPreview })
    $cf.Controls.Add($tbE); $script:calcExpr = $tbE
    $lblR = New-Object System.Windows.Forms.Label
    $lblR.AutoSize = $false; $lblR.TextAlign = "MiddleRight"; $lblR.BorderStyle = "FixedSingle"
    $lblR.BackColor = [System.Drawing.Color]::FromArgb(44, 38, 35); $lblR.ForeColor = $orange; $lblR.Font = $script:calcFontRes
    $lblR.Location = New-Object System.Drawing.Point(12, 52); $lblR.Size = New-Object System.Drawing.Size(244, 36)
    $cf.Controls.Add($lblR); $script:calcRes = $lblR
    $defs = @(
        @("C", "C", 0, 0, 1, "op"), @([string][char]0x2190, "BS", 0, 1, 1, "op"), @("(", "(", 0, 2, 1, "op"), @(")", ")", 0, 3, 1, "op"),
        @([string][char]0x221A, ([string][char]0x221A + "("), 1, 0, 1, "op"), @("^", "^", 1, 1, 1, "op"), @("%", "%", 1, 2, 1, "op"), @([string][char]0xF7, "/", 1, 3, 1, "op"),
        @("7", "7", 2, 0, 1, "num"), @("8", "8", 2, 1, 1, "num"), @("9", "9", 2, 2, 1, "num"), @([string][char]0xD7, "*", 2, 3, 1, "op"),
        @("4", "4", 3, 0, 1, "num"), @("5", "5", 3, 1, 1, "num"), @("6", "6", 3, 2, 1, "num"), @([string][char]0x2212, "-", 3, 3, 1, "op"),
        @("1", "1", 4, 0, 1, "num"), @("2", "2", 4, 1, 1, "num"), @("3", "3", 4, 2, 1, "num"), @("+", "+", 4, 3, 1, "op"),
        @("0", "0", 5, 0, 1, "num"), @(".", ".", 5, 1, 1, "num"), @("=", "=", 5, 2, 2, "eq")
    )
    foreach ($d in $defs) {
        $btn = New-Object System.Windows.Forms.Button
        $btn.Text = $d[0]; $btn.Tag = $d[1]; $btn.TabStop = $false; $btn.FlatStyle = "Flat"; $btn.FlatAppearance.BorderSize = 0
        $btn.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold); $btn.ForeColor = $white
        $btn.Location = New-Object System.Drawing.Point((12 + $d[3] * 62), (96 + $d[2] * 48))
        $btn.Size = New-Object System.Drawing.Size((58 + ($d[4] - 1) * 62), 44)
        if ($d[5] -eq "num") { $btn.BackColor = [System.Drawing.Color]::FromArgb(60, 52, 48) }
        elseif ($d[5] -eq "eq") { $btn.BackColor = $orange }
        else { $btn.BackColor = [System.Drawing.Color]::FromArgb(70, 40, 35) }
        $btn.Add_Click({ param($s, $e); Invoke-CalcButton ([string]$s.Tag) })
        $cf.Controls.Add($btn)
    }
    $cf.Add_KeyDown({ param($s, $e)
        if ($e.KeyCode -eq "Escape") { $e.Handled = $true; $e.SuppressKeyPress = $true; $s.Close() }
        elseif ($e.KeyCode -eq "Return") { $e.Handled = $true; $e.SuppressKeyPress = $true; Invoke-CalcEnter }
        elseif ($e.Control -and $e.KeyCode -eq "L") { $e.Handled = $true; $e.SuppressKeyPress = $true; $script:calcExpr.Text = "" }
    })
    $cf.Add_FormClosed({ $script:calcForm = $null })
    $script:calcForm = $cf; $cf.Show(); $cf.Activate(); [void]$tbE.Focus()
}

# ---------- Глобальная горячая клавиша ----------
# Сочетание хранится строкой вида "Ctrl+Alt+C". Нужен Ctrl или Alt, иначе клавиша перехватывала бы обычный ввод.
function ConvertFrom-Hotkey($str) {
    $mods = 0; $key = $null
    foreach ($part in ([string]$str).Split("+")) {
        $p = $part.Trim()
        if ($p -eq "") { return $null }
        if ($p -match '^(ctrl|control)$') { $mods = $mods -bor 2 }
        elseif ($p -match '^alt$') { $mods = $mods -bor 1 }
        elseif ($p -match '^shift$') { $mods = $mods -bor 4 }
        elseif ($null -eq $key) { $key = $p }
        else { return $null }
    }
    if ($null -eq $key -or ($mods -band 3) -eq 0) { return $null }
    if ($key -notmatch '^[A-Za-z0-9]+$') { return $null }
    if ($key -match '^[0-9]+$') { if ($key.Length -gt 1) { return $null }; $key = "D$key" }
    try { $k = [System.Enum]::Parse([System.Windows.Forms.Keys], $key, $true) } catch { return $null }
    $vk = [int]$k
    if ($vk -le 0 -or $vk -gt 254 -or (16, 17, 18, 91, 92) -contains $vk) { return $null }
    return @{ mods = $mods; vk = $vk }
}
function Update-CalcStatusLabel {
    if ($null -eq $script:lblCalcStatus -or $script:lblCalcStatus.IsDisposed) { return }
    $script:lblCalcStatus.Text = $(switch ($script:calcHotkeyStatus) { "busy" { T "calcHotkeyBusy" } "bad" { T "calcHotkeyBad" } default { "" } })
}
function Update-CalcHotkey {
    $want = if ([bool]$script:cfg.calcEnabled) { [string]$script:cfg.calcHotkey } else { "" }
    if ($want -eq $script:calcHkKey) { return }
    $script:calcHkKey = $want; $script:calcHotkeyStatus = ""
    if ($null -ne $script:calcHk) { $script:calcHk.Unregister() }
    if ($want -eq "") {
        if ($null -ne $script:calcForm -and -not $script:calcForm.IsDisposed) { $script:calcForm.Close() }
        return
    }
    $hk = ConvertFrom-Hotkey $want
    if ($null -eq $hk) { $script:calcHotkeyStatus = "bad"; return }
    try {
        if ($null -eq $script:calcHk) {
            # окно-приёмник WM_HOTKEY компилируется один раз и только если калькулятор включён
            if (-not ([System.Management.Automation.PSTypeName]'ClawdHotKey').Type) {
                Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @"
using System;
using System.Windows.Forms;
using System.Runtime.InteropServices;
public class ClawdHotKey : NativeWindow, IDisposable
{
    [DllImport("user32.dll")] private static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
    [DllImport("user32.dll")] private static extern bool UnregisterHotKey(IntPtr hWnd, int id);
    private const int WM_HOTKEY = 0x0312;
    private bool registered;
    public event EventHandler Pressed;
    public ClawdHotKey()
    {
        CreateParams cp = new CreateParams();
        cp.Parent = new IntPtr(-3);
        CreateHandle(cp);
    }
    public bool Register(uint mods, uint vk)
    {
        Unregister();
        registered = RegisterHotKey(Handle, 1, mods | 0x4000, vk);
        return registered;
    }
    public void Unregister()
    {
        if (registered) { UnregisterHotKey(Handle, 1); registered = false; }
    }
    protected override void WndProc(ref Message m)
    {
        if (m.Msg == WM_HOTKEY && Pressed != null) { Pressed(this, EventArgs.Empty); }
        base.WndProc(ref m);
    }
    public void Dispose() { Unregister(); DestroyHandle(); }
}
"@
            }
            $script:calcHk = New-Object ClawdHotKey
            $script:calcHk.add_Pressed({ try { Open-CalcWindow } catch { } })
        }
        if (-not $script:calcHk.Register([uint32]$hk.mods, [uint32]$hk.vk)) { $script:calcHotkeyStatus = "busy" }
    } catch { $script:calcHotkeyStatus = "busy" }
}

$listener = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, $PORT)
try { $listener.Start() } catch { [System.Windows.Forms.MessageBox]::Show(((T "portBusy") -f $PORT), "Clawd"); exit }

$timer = New-Object System.Windows.Forms.Timer
function Apply-RuntimeSettings {
    $script:P = [int]$script:cfg.pixelSize; $script:MASCOT = [string]$script:cfg.mascot
    $timer.Interval = if ($script:cfg.powerSave) { 120 } else { 33 }
    Update-CalcHotkey
    $wantWin = [bool]$script:cfg.statsEnabled -and ([string]$script:cfg.statsPosition -eq "window")
    if ($wantWin -and -not $script:statsForm.Visible) { $script:statsForm.Show() }
    elseif (-not $wantWin -and $script:statsForm.Visible) { $script:statsForm.Hide() }
    if ($script:petHidden -and -not $wantWin) { $script:petHidden = $false; $form.Show() }
}
Apply-RuntimeSettings

$timer.Add_Tick({
    if (Test-Path $settingsPath) {
        $wt = (Get-Item $settingsPath).LastWriteTime
        if ($wt -gt $script:lastSettingsWrite) { $script:lastSettingsWrite = $wt; $script:cfg = Load-Config; Apply-RuntimeSettings }
    }
    while ($listener.Pending()) {
        $client = $listener.AcceptTcpClient()
        try {
            $stream = $client.GetStream(); $stream.ReadTimeout = 300
            $buf = New-Object byte[] 2048; $n = $stream.Read($buf, 0, 2048)
            $req = [System.Text.Encoding]::UTF8.GetString($buf, 0, $n)
            if ($req -match "GET /([^\s\?]+)(?:\?([^\s]+))?") {
                $name = $Matches[1]; $qs = $Matches[2]
                if ($name -eq "stats" -and $qs) {
                    foreach ($pair in @("cpu", "ram", "gpu")) {
                        if ($qs -match "(?:^|&)$pair=([^&]+)") { $m = $Matches[1]; $script:stats[$pair] = if ($m -match '^\d+(\.\d+)?$') { [double]$m } else { $null } }
                    }
                }
                if (("idle", "working", "attention", "critical", "done", "coding") -contains $name) {
                    $script:state = $name; $script:since = [DateTime]::Now; $script:customMsg = ""
                    if ($qs -and $qs -match "msg=([^&]+)") { $script:customMsg = [System.Uri]::UnescapeDataString($Matches[1]) }
                }
            }
            $resp = [System.Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Length: 2`r`nConnection: close`r`n`r`nok")
            $stream.Write($resp, 0, $resp.Length)
        } catch { } finally { $client.Close() }
    }
    if ($script:state -eq "poke") {
        $lim = if ($script:pokeAngry) { 2.5 } else { 1.4 }
        if (([DateTime]::Now - $script:since).TotalSeconds -gt $lim) {
            if ($script:prevState -eq "done") { $script:state = "idle"; $script:customMsg = "" } else { $script:state = $script:prevState; $script:customMsg = $script:prevMsg }
            $script:since = [DateTime]::Now
        }
    }
    if ($script:state -eq "done" -and ([DateTime]::Now - $script:since).TotalSeconds -gt 4) { $script:state = "idle"; $script:customMsg = "" }
    $form.Invalidate()
    if ($script:statsForm.Visible) { $script:statsForm.Invalidate() }
})
$timer.Start()
# запускаем без привязки к окну питомца, чтобы закрытие питомца не гасило отдельный счётчик
$ctx = New-Object System.Windows.Forms.ApplicationContext
$form.Show()
[System.Windows.Forms.Application]::Run($ctx)
$timer.Stop(); $listener.Stop(); if ($null -ne $script:calcHk) { $script:calcHk.Dispose() }




param(
    [ValidateSet('Inspect','Tap','TextTap','Profile','CaptureSet','Restore','Key')][string]$Action = 'Inspect',
    [string]$Name = 'current',
    [int]$X = 0,
    [int]$Y = 0,
    [string]$Label,
    [string]$Profile = 'phone'
)
$ErrorActionPreference = 'Stop'
$adb = 'C:\Users\echar\AppData\Local\Android\Sdk\platform-tools\adb.exe'
$serial = '192.168.1.41:38071'
$captureRoot = Split-Path $PSScriptRoot -Parent
function Invoke-Adb {
    & $adb -s $serial @args
    if ($LASTEXITCODE -ne 0) { throw 'Samsung connection failed; stopping to preserve the current state.' }
}
function Set-Profile([string]$target) {
    switch ($target) {
        'phone' { Invoke-Adb shell wm size 1440x2880; Invoke-Adb shell wm density 600 }
        'tablet-7' { Invoke-Adb shell wm size 1200x1920; Invoke-Adb shell wm density 320 }
        'tablet-10' { Invoke-Adb shell wm size 1600x2560; Invoke-Adb shell wm density 320 }
    }
    Start-Sleep -Milliseconds 1700
}
function Read-Ui([string]$target) {
    Invoke-Adb shell uiautomator dump /sdcard/window.xml | Out-Null
    Invoke-Adb pull /sdcard/window.xml $target | Out-Null
    return [xml](Get-Content -Raw -LiteralPath $target)
}
function Inspect-Screen {
    $xml = Read-Ui (Join-Path $PSScriptRoot "$Name.xml")
    & $adb -s $serial exec-out screencap -p > (Join-Path $PSScriptRoot "$Name.png")
    $xml.SelectNodes('//node[string-length(@text)>0 or @clickable="true"]') | ForEach-Object {
        [pscustomobject]@{Text=$_.text; Desc=$_.GetAttribute('content-desc'); Click=$_.clickable; Bounds=$_.bounds}
    } | Format-Table -AutoSize
}
switch ($Action) {
    'Inspect' { Inspect-Screen }
    'Tap' { Invoke-Adb shell input tap $X $Y; Start-Sleep -Milliseconds 2300; Inspect-Screen }
    'Key' { Invoke-Adb shell input keyevent $X; Start-Sleep -Milliseconds 900; Inspect-Screen }
    'TextTap' {
        $xml = Read-Ui (Join-Path $PSScriptRoot 'before-tap.xml')
        $matches = @($xml.SelectNodes('//node') | Where-Object { $_.text -eq $Label })
        if ($matches.Count -ne 1) { throw "Expected one match for $Label; found $($matches.Count)" }
        $bounds = [regex]::Matches($matches[0].bounds, '\d+') | ForEach-Object { [int]$_.Value }
        Invoke-Adb shell input tap ([int](($bounds[0]+$bounds[2])/2)) ([int](($bounds[1]+$bounds[3])/2))
        Start-Sleep -Milliseconds 2600
        Inspect-Screen
    }
    'Profile' { Set-Profile $Profile; Inspect-Screen }
    'CaptureSet' {
        try {
            foreach ($target in @('phone','tablet-7','tablet-10')) {
                Set-Profile $target
                $dest = Join-Path $captureRoot $target
                New-Item -ItemType Directory -Force $dest | Out-Null
                $null = Read-Ui (Join-Path $PSScriptRoot "$Name-$target.xml")
                $first = Join-Path $PSScriptRoot 'stability-first.png'
                $second = Join-Path $dest "$Name.png"
                & $adb -s $serial exec-out screencap -p > $first
                Start-Sleep -Milliseconds 800
                & $adb -s $serial exec-out screencap -p > $second
                $stable = (Get-FileHash $first).Hash -eq (Get-FileHash $second).Hash
                if (!$stable) { throw "Screen not stable for $Name / $target" }
                Write-Output "$target / $Name : stable"
            }
        } finally { Set-Profile 'phone' }
    }
    'Restore' {
        Invoke-Adb shell wm size reset
        Invoke-Adb shell wm density reset
        Invoke-Adb shell settings delete global policy_control
        Invoke-Adb shell wm size
        Invoke-Adb shell wm density
        Invoke-Adb shell settings get global policy_control
    }
}

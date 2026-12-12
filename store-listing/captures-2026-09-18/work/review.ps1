param([switch]$Extras)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$captureRoot = Split-Path $PSScriptRoot -Parent
foreach ($profile in @('phone', 'tablet-7', 'tablet-10')) {
    $files = @(Get-ChildItem -LiteralPath (Join-Path $captureRoot $profile) -Filter '*.png' | Sort-Object Name)
    if ($Extras) { $files = @($files | Where-Object { $_.Name -match '^(09|10)_' }) }
    $columns = if ($Extras) { 2 } else { 4 }
    $sheet = [System.Drawing.Bitmap]::new(($columns*300), ([int][math]::Ceiling($files.Count/$columns)*650))
    $canvas = [System.Drawing.Graphics]::FromImage($sheet)
    $canvas.Clear([System.Drawing.Color]::FromArgb(32,32,32))
    $font = [System.Drawing.Font]::new('Arial', 12)
    for ($i=0; $i -lt $files.Count; $i++) {
        $img = [System.Drawing.Image]::FromFile($files[$i].FullName)
        $x = ($i % $columns)*300
        $y = [int][math]::Floor($i/$columns)*650
        $scale = [math]::Min(288.0/$img.Width, 605.0/$img.Height)
        $canvas.DrawImage($img, [int]($x+6), [int]($y+30), [int]($img.Width*$scale), [int]($img.Height*$scale))
        $canvas.DrawString($files[$i].BaseName, $font, [System.Drawing.Brushes]::White, $x+5, $y+5)
        Write-Output "$profile / $($files[$i].Name): $($img.Width)x$($img.Height)"
        $img.Dispose()
    }
    $suffix = if ($Extras) { '-extras' } else { '' }
    $sheet.Save((Join-Path $PSScriptRoot "review-$profile$suffix.jpg"), [System.Drawing.Imaging.ImageFormat]::Jpeg)
    $font.Dispose(); $canvas.Dispose(); $sheet.Dispose()
}
foreach ($file in Get-ChildItem -LiteralPath (Join-Path $captureRoot 'phone') -Filter '*.png') {
    $scene = $file.BaseName
    $signatures = @()
    foreach ($profile in @('phone','tablet-7','tablet-10')) {
        [xml]$xml = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot "$scene-$profile.xml")
        $signatures += ($xml.SelectNodes('//node[string-length(@text)>0]') | ForEach-Object { $_.text }) -join '|'
    }
    if (@($signatures | Select-Object -Unique).Count -ne 1) { throw "Different scene text across formats: $scene" }
    Write-Output "$scene : same text and dice values across all formats"
}

param([switch]$AllowFallback)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = 'C:\Users\echar\AndroidStudioProjects\SaikoroDojo\store-listing\captures-2026-09-18'
$inputRoot = Join-Path $root 'idiomas'
$outputRoot = Join-Path $root 'play-store-9x16'
$targets = [ordered]@{ 'phone' = @(1080,1920); 'tablet-7' = @(1440,2560); 'tablet-10' = @(1800,3200) }
$report = [System.Collections.Generic.List[object]]::new()
$missing = [System.Collections.Generic.List[string]]::new()
foreach ($language in @('espanol','ingles','catalan')) {
    foreach ($device in $targets.Keys) {
        $destinationFolder = Join-Path $outputRoot "$language\$device"
        New-Item -ItemType Directory -Path $destinationFolder -Force | Out-Null
        foreach ($reference in (Get-ChildItem -LiteralPath "$inputRoot\espanol\$device" -Filter '*.png' | Sort-Object Name)) {
            $source = Join-Path $inputRoot "$language\$device\$($reference.Name)"
            $reused = $false
            if (-not (Test-Path -LiteralPath $source)) {
                if ($AllowFallback) {
                    $candidates = @('tablet-7','tablet-10','phone') | Where-Object { $_ -ne $device }
                    foreach ($candidate in $candidates) {
                        $alternative = Join-Path $inputRoot "$language\$candidate\$($reference.Name)"
                        if (Test-Path -LiteralPath $alternative) { $source = $alternative; $reused = $true; break }
                    }
                }
                if (-not (Test-Path -LiteralPath $source)) { $missing.Add("$language/$device/$($reference.Name)"); continue }
            }
            $destination = Join-Path $destinationFolder $reference.Name
            if (Test-Path -LiteralPath $destination) { throw "Output exists: $destination" }
            $sourceHash = (Get-FileHash -LiteralPath $source).Hash
            $image = [System.Drawing.Bitmap]::new($source)
            $width, $height = $targets[$device]
            $canvas = [System.Drawing.Bitmap]::new($width, $height, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
            $graphics = [System.Drawing.Graphics]::FromImage($canvas)
            $background = $image.GetPixel(2,2)
            $graphics.Clear([System.Drawing.Color]::FromArgb($background.R,$background.G,$background.B))
            $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
            $scale = [Math]::Min($width / [double]$image.Width, $height / [double]$image.Height)
            $drawWidth = [int][Math]::Round($image.Width * $scale)
            $drawHeight = [int][Math]::Round($image.Height * $scale)
            $x = [int][Math]::Floor(($width - $drawWidth)/2.0)
            $y = [int][Math]::Floor(($height - $drawHeight)/2.0)
            $attributes = [System.Drawing.Imaging.ImageAttributes]::new()
            $attributes.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
            $rect = [System.Drawing.Rectangle]::new($x,$y,$drawWidth,$drawHeight)
            $graphics.DrawImage($image,$rect,0,0,$image.Width,$image.Height,[System.Drawing.GraphicsUnit]::Pixel,$attributes)
            $canvas.Save($destination,[System.Drawing.Imaging.ImageFormat]::Png)
            $sourceWidth = $image.Width
            $sourceHeight = $image.Height
            $attributes.Dispose(); $graphics.Dispose(); $canvas.Dispose(); $image.Dispose()
            if ((Get-FileHash -LiteralPath $source).Hash -ne $sourceHash) { throw "Original changed: $source" }
            $bytes = [System.IO.File]::ReadAllBytes($destination)
            $check = [System.Drawing.Bitmap]::new($destination)
            if ($check.Width -ne $width -or $check.Height -ne $height -or $check.Width * 16 -ne $check.Height * 9 -or $bytes.Length -gt 8000000 -or $bytes[24] -ne 8 -or $bytes[25] -ne 2) { throw "Invalid output: $destination" }
            $check.Dispose()
            $report.Add([PSCustomObject]@{Language=$language;Device=$device;File=$reference.Name;Width=$width;Height=$height;Bytes=$bytes.Length;Source=$source;SourceWidth=$sourceWidth;SourceHeight=$sourceHeight;SourceSHA256=$sourceHash;ReusedOtherDevice=$reused;PaddingLeft=$x;PaddingTop=$y;PaddingRight=($width-$x-$drawWidth);PaddingBottom=($height-$y-$drawHeight);Output=$destination})
        }
    }
}
$report | Export-Csv -LiteralPath "$outputRoot\validation.csv" -NoTypeInformation -Encoding UTF8
$report | Group-Object Language,Device | Select-Object Name,Count | Format-Table -AutoSize
"Total: $($report.Count); reused from another device: $(@($report | Where-Object ReusedOtherDevice).Count); maximum bytes: $(($report | Measure-Object Bytes -Maximum).Maximum)"
if ($missing.Count) { 'Missing:'; $missing }

foreach ($language in @('espanol','ingles','catalan')) {
    foreach ($device in $targets.Keys) {
        $files = @(Get-ChildItem -LiteralPath "$outputRoot\$language\$device" -Filter '*.png' | Sort-Object Name)
        if (-not $files.Count) { continue }
        $sheet = [System.Drawing.Bitmap]::new(1350,1020)
        $g = [System.Drawing.Graphics]::FromImage($sheet)
        $g.Clear([System.Drawing.Color]::White)
        $font = [System.Drawing.Font]::new('Arial',12)
        for ($i=0; $i -lt $files.Count; $i++) {
            $img = [System.Drawing.Image]::FromFile($files[$i].FullName)
            $sx = ($i % 5)*270
            $sy = [Math]::Floor($i/5)*510
            $g.DrawString("$language $device $($files[$i].Name.Substring(0,2))",$font,[System.Drawing.Brushes]::Black,$sx,$sy)
            $g.DrawImage($img,[int]$sx,[int]($sy+25),270,480)
            $img.Dispose()
        }
        $sheet.Save("$root\work\review-$language-$device.jpg",[System.Drawing.Imaging.ImageFormat]::Jpeg)
        $font.Dispose(); $g.Dispose(); $sheet.Dispose()
    }
}

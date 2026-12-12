Add-Type -AssemblyName System.Drawing
$root = 'C:\Users\echar\AndroidStudioProjects\SaikoroDojo\store-listing\captures-2026-09-18'
$hashes = @{}
Get-ChildItem -LiteralPath "$root\idiomas" -Recurse -Filter '*.png' | ForEach-Object { $hashes[(Get-FileHash -LiteralPath $_.FullName).Hash] = $true }
$files = @(Get-ChildItem -LiteralPath 'C:\Users\echar\.codex\generated_images\01a0ae6d-605b-7d40-8b06-a4bcea8fd746' -Filter '*.png' | Where-Object { -not $hashes.ContainsKey((Get-FileHash -LiteralPath $_.FullName).Hash) })
$sheet = [System.Drawing.Bitmap]::new(1400, [int]([Math]::Ceiling($files.Count / 5.0) * 490))
$g = [System.Drawing.Graphics]::FromImage($sheet)
$g.Clear([System.Drawing.Color]::White)
$font = [System.Drawing.Font]::new('Arial', 12)
for ($i = 0; $i -lt $files.Count; $i++) {
    $img = [System.Drawing.Image]::FromFile($files[$i].FullName)
    $x = ($i % 5) * 280
    $y = [Math]::Floor($i / 5) * 490
    $g.DrawString("$i $($files[$i].BaseName.Substring(5,8))", $font, [System.Drawing.Brushes]::Black, $x, $y)
    $scale = [Math]::Min(270.0 / $img.Width, 460.0 / $img.Height)
    $g.DrawImage($img, [int]$x, [int]($y + 25), [int]($img.Width * $scale), [int]($img.Height * $scale))
    $img.Dispose()
}
$sheet.Save("$root\work\unmatched-review.jpg", [System.Drawing.Imaging.ImageFormat]::Jpeg)
$g.Dispose()
$sheet.Dispose()
$font.Dispose()

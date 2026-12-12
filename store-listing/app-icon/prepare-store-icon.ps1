$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$source = 'C:\Users\echar\AndroidStudioProjects\SaikoroDojo\app\src\main\res\drawable\saikoro_dojo_die.png'
$destination = Join-Path $PSScriptRoot 'dice-deck-store-icon-512.png'
if (Test-Path -LiteralPath $destination) { throw 'Output already exists.' }
$originalHash = (Get-FileHash -LiteralPath $source).Hash
$inputImage = [System.Drawing.Bitmap]::new($source)
$outputImage = [System.Drawing.Bitmap]::new(512,512,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$graphics = [System.Drawing.Graphics]::FromImage($outputImage)
$graphics.Clear([System.Drawing.Color]::FromArgb(14,24,37))
$graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
$attributes = [System.Drawing.Imaging.ImageAttributes]::new()
$attributes.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
$graphics.DrawImage($inputImage,[System.Drawing.Rectangle]::new(0,0,512,512),0,0,$inputImage.Width,$inputImage.Height,[System.Drawing.GraphicsUnit]::Pixel,$attributes)
$outputImage.Save($destination,[System.Drawing.Imaging.ImageFormat]::Png)
$attributes.Dispose()
$graphics.Dispose()
$outputImage.Dispose()
$inputImage.Dispose()
$bytes = [System.IO.File]::ReadAllBytes($destination)
$check = [System.Drawing.Bitmap]::new($destination)
if ($check.Width -ne 512 -or $check.Height -ne 512 -or $bytes.Length -gt 1000000 -or $bytes[24] -ne 8 -or $bytes[25] -ne 2) { throw 'Invalid store icon.' }
if ((Get-FileHash -LiteralPath $source).Hash -ne $originalHash) { throw 'Original was changed.' }
[PSCustomObject]@{Path=$destination;Width=$check.Width;Height=$check.Height;Bytes=$bytes.Length;PixelFormat=$check.PixelFormat}
$check.Dispose()

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$source = 'C:\Users\echar\Downloads\in_reference_to_data_image_image_1_keep_the_exact_same_promotional_banner.png'
$destination = Join-Path $PSScriptRoot 'dice-deck-feature-graphic-1024x500.png'
if (Test-Path -LiteralPath $destination) { throw 'Output already exists.' }
$originalHash = (Get-FileHash -LiteralPath $source).Hash
$inputImage = [System.Drawing.Bitmap]::new($source)
$outputImage = [System.Drawing.Bitmap]::new(1024,500,[System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$graphics = [System.Drawing.Graphics]::FromImage($outputImage)
$graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
$attributes = [System.Drawing.Imaging.ImageAttributes]::new()
$attributes.SetWrapMode([System.Drawing.Drawing2D.WrapMode]::TileFlipXY)
$scaledWidth = [int][Math]::Round($inputImage.Width * 500.0 / $inputImage.Height)
$left = [int][Math]::Floor((1024 - $scaledWidth) / 2.0)
$right = 1024 - $left - $scaledWidth
$graphics.DrawImage($inputImage,[System.Drawing.Rectangle]::new(0,0,$left,500),0,0,1,$inputImage.Height,[System.Drawing.GraphicsUnit]::Pixel,$attributes)
$graphics.DrawImage($inputImage,[System.Drawing.Rectangle]::new($left+$scaledWidth,0,$right,500),($inputImage.Width-1),0,1,$inputImage.Height,[System.Drawing.GraphicsUnit]::Pixel,$attributes)
$graphics.DrawImage($inputImage,[System.Drawing.Rectangle]::new($left,0,$scaledWidth,500),0,0,$inputImage.Width,$inputImage.Height,[System.Drawing.GraphicsUnit]::Pixel,$attributes)
$outputImage.Save($destination,[System.Drawing.Imaging.ImageFormat]::Png)
$graphics.Dispose()
$attributes.Dispose()
$outputImage.Dispose()
$inputImage.Dispose()
$result = [System.Drawing.Bitmap]::new($destination)
$bytes = [System.IO.File]::ReadAllBytes($destination)
if ($result.Width -ne 1024 -or $result.Height -ne 500 -or $bytes[24] -ne 8 -or $bytes[25] -ne 2 -or $bytes.Length -gt 15000000) { throw 'Invalid feature graphic.' }
if ((Get-FileHash -LiteralPath $source).Hash -ne $originalHash) { throw 'Source was changed.' }
[PSCustomObject]@{Path=$destination;Width=$result.Width;Height=$result.Height;Bytes=$bytes.Length;PixelFormat=$result.PixelFormat}
$result.Dispose()

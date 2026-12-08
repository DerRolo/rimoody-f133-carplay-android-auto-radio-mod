# logo_resize.ps1 - convert all JPGs on the USB stick to 1024x600 boot logos
# Usage:  powershell -ExecutionPolicy Bypass -File logo_resize.ps1 -Drive L:\
# Result: <Drive>\logo\logo1.jpg, logo2.jpg, ... (center-cropped, not stretched)
# On the radio: Settings -> Factory Set -> password 1983 -> Select logo card = External Card
param(
  [string]$Drive = "L:\",
  [int]$Width = 1024,
  [int]$Height = 600
)
Add-Type -AssemblyName System.Drawing
$outDir = Join-Path $Drive "logo"
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$enc = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$ep = New-Object System.Drawing.Imaging.EncoderParameters 1
$ep.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter ([System.Drawing.Imaging.Encoder]::Quality, [long]90)
$i = 1
Get-ChildItem $Drive -Filter *.jpg | ForEach-Object {
  $src = [System.Drawing.Image]::FromFile($_.FullName)
  if ($src.Width -lt $Width -or $src.Height -lt $Height) {
    Write-Warning "$($_.Name) is only $($src.Width)x$($src.Height) - result will be blurry"
  }
  $s = [Math]::Max($Width / $src.Width, $Height / $src.Height)
  $sw = $Width / $s; $sh = $Height / $s
  $bmp = New-Object System.Drawing.Bitmap $Width, $Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = 'HighQualityBicubic'
  $g.DrawImage($src,
    (New-Object System.Drawing.RectangleF 0, 0, $Width, $Height),
    (New-Object System.Drawing.RectangleF (($src.Width - $sw) / 2), (($src.Height - $sh) / 2), $sw, $sh),
    [System.Drawing.GraphicsUnit]::Pixel)
  $out = Join-Path $outDir "logo$i.jpg"
  $bmp.Save($out, $enc, $ep)
  "$($_.Name)  ->  logo\logo$i.jpg"
  $g.Dispose(); $bmp.Dispose(); $src.Dispose(); $i++
}
"Done."

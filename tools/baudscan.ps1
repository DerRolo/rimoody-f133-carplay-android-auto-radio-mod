# baudscan.ps1 - capture the radio's boot log at several baud rates
# Usage:  powershell -ExecutionPolicy Bypass -File baudscan.ps1 -Port COM6
# Wiring: adapter RX -> PE2, adapter GND -> radio ground, adapter TX not connected
# Close PuTTY before running (the COM port must be free).
param(
  [string]$Port = "COM6",
  [int[]]$Rates = @(115200, 230400, 460800, 500000, 921600, 1000000, 1500000),
  [int]$Seconds = 20,
  [string]$OutDir = "$env:USERPROFILE\Desktop"
)
foreach ($r in $Rates) {
  Read-Host "Radio OFF, press Enter, then switch radio ON immediately ($r baud)"
  $p = New-Object System.IO.Ports.SerialPort $Port, $r, None, 8, One
  $p.ReadBufferSize = 1048576
  $p.Open()
  $ms = New-Object System.IO.MemoryStream
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($sw.Elapsed.TotalSeconds -lt $Seconds) {
    $n = $p.BytesToRead
    if ($n -gt 0) { $b = New-Object byte[] $n; [void]$p.Read($b, 0, $n); $ms.Write($b, 0, $n) }
    Start-Sleep -Milliseconds 20
  }
  $p.Close()
  $all = $ms.ToArray()
  $file = Join-Path $OutDir "radio_$r.bin"
  [IO.File]::WriteAllBytes($file, $all)
  $nz = @($all | Where-Object { $_ -ne 0 })
  $ok = @($nz | Where-Object { ($_ -ge 32 -and $_ -le 126) -or $_ -eq 10 -or $_ -eq 13 }).Count
  $pct = if ($nz.Count) { [math]::Round(100 * $ok / $nz.Count) } else { 0 }
  "{0,8} baud: {1,7} bytes, {2,3}% readable -> {3}" -f $r, $nz.Count, $pct, $file
}
"Done. The baud rate with ~95%+ readable text is the right one (radio: 115200 for BOOT0, 500000 for Melis)."

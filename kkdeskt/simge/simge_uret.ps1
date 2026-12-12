# KKdeskt simge üretici: logodaki ">||<" KK işaretini vektör olarak yeniden çizer,
# PNG (16-1024) ve ICO dosyalarını üretir. Çalıştır: powershell -File simge_uret.ps1
Add-Type -AssemblyName System.Drawing
$out = $PSScriptRoot
$bg  = [System.Drawing.Color]::FromArgb(255, 43, 43, 43)    # koyu antrasit zemin
$fg  = [System.Drawing.Color]::FromArgb(255, 236, 236, 236) # açık gri çizgi

function New-Icon([int]$n) {
  $b = New-Object System.Drawing.Bitmap $n, $n
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.SmoothingMode = 'AntiAlias'; $g.PixelOffsetMode = 'HighQuality'
  $g.Clear([System.Drawing.Color]::Transparent)
  $s = $n / 1024.0
  # yuvarlatılmış kare zemin
  $r = 180 * $s; $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $p.AddArc(0,0,2*$r,2*$r,180,90); $p.AddArc($n-2*$r,0,2*$r,2*$r,270,90)
  $p.AddArc($n-2*$r,$n-2*$r,2*$r,2*$r,0,90); $p.AddArc(0,$n-2*$r,2*$r,2*$r,90,90); $p.CloseFigure()
  $g.FillPath((New-Object System.Drawing.SolidBrush $bg), $p)
  # işaret: çerçeve 275 birimlik karede, 1024'te 160..864 arasına oturur
  $k = 704 / 275.0; $o = 160
  function X($v){ ($o + $v*$k) * $s }
  $w = [Math]::Max(1.0, 11 * $k * $s)
  $pen = New-Object System.Drawing.Pen $fg, $w
  $pen.LineJoin = 'Miter'
  $g.DrawRectangle($pen, (X 0), (X 0), 275*$k*$s, 275*$k*$s)
  $br = New-Object System.Drawing.SolidBrush $fg
  $g.FillRectangle($br, (X 118), (X 25), 12*$k*$s, 225*$k*$s)   # sol dikme
  $g.FillRectangle($br, (X 144), (X 25), 12*$k*$s, 225*$k*$s)   # sağ dikme
  $g.FillRectangle($br, (X 130), (X 128), 14*$k*$s, 7*$k*$s)    # orta bağ
  $g.DrawLines($pen, [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF (X 30),(X 28)),(New-Object System.Drawing.PointF (X 108),(X 135)),(New-Object System.Drawing.PointF (X 30),(X 247))))
  $g.DrawLines($pen, [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF (X 245),(X 28)),(New-Object System.Drawing.PointF (X 167),(X 135)),(New-Object System.Drawing.PointF (X 245),(X 247))))
  $g.Dispose(); return $b
}

$pngs = @{}
foreach ($n in 16,24,32,48,64,128,256,512,1024) {
  $b = New-Icon $n; $f = Join-Path $out "icon_$n.png"; $b.Save($f, [System.Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
  $pngs[$n] = [IO.File]::ReadAllBytes($f)
}

# ICO: PNG gömülü girişler (Windows Vista ve sonrası)
$sizes = 16,24,32,48,64,128,256
$ms = New-Object IO.MemoryStream; $bw = New-Object IO.BinaryWriter $ms
$bw.Write([UInt16]0); $bw.Write([UInt16]1); $bw.Write([UInt16]$sizes.Count)
$off = 6 + 16 * $sizes.Count
foreach ($n in $sizes) {
  $d = if ($n -ge 256) { 0 } else { $n }
  $bw.Write([byte]$d); $bw.Write([byte]$d); $bw.Write([byte]0); $bw.Write([byte]0)
  $bw.Write([UInt16]1); $bw.Write([UInt16]32); $bw.Write([UInt32]$pngs[$n].Length); $bw.Write([UInt32]$off)
  $off += $pngs[$n].Length
}
foreach ($n in $sizes) { $bw.Write($pngs[$n]) }
[IO.File]::WriteAllBytes((Join-Path $out 'icon.ico'), $ms.ToArray())
"Tamam: $out"

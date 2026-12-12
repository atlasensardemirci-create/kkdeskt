# KKdeskt kurulum betiği
# Bu bilgisayara KKdeskt'i kalıcı olarak kurar ve kalıcı parolayı ayarlar.
# Sonunda bu bilgisayarın kimlik numarasını gösterir; diğerleri bu numara ve parolayla bağlanır.
# Çalıştırma: KKdeskt-Kur.cmd dosyasına çift tıklayın.
#   İsteğe bağlı: -Tailscale -Ad ofis-pc  (Tailscale ağına da ekler)

param([switch]$Tailscale, [string]$Ad = '')

$ErrorActionPreference = 'Stop'
$MsiUrl = 'https://github.com/atlasensardemirci-create/kkdeskt/releases/download/kkdeskt-son/KKdeskt-1.5.5-x86_64.msi'

# Yönetici yetkisi (Windows izin sorusu)
$yonetici = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $yonetici) {
    $ek = ''
    if ($Tailscale) { $ek += ' -Tailscale' }
    if ($Ad) { $ek += " -Ad $Ad" }
    Start-Process powershell -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"$ek"
    exit
}

$Kayit = Join-Path $env:PUBLIC 'kkdeskt-kurulum.log'
Start-Transcript -Path $Kayit -Append | Out-Null
trap {
    Write-Host ""
    Write-Host "HATA: $_" -ForegroundColor Red
    Write-Host "Kayıt dosyası: $Kayit"
    Stop-Transcript | Out-Null
    Read-Host "Kapatmak için Enter'a basın"
    exit 1
}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host "KKdeskt kuruluyor, lütfen bekleyin..." -ForegroundColor Green

# 1) KKdeskt
$kk = "$env:ProgramFiles\KKdeskt\KKdeskt.exe"
if (-not (Test-Path $kk)) {
    $msi = Join-Path $env:TEMP 'KKdeskt.msi'
    Invoke-WebRequest -Uri $MsiUrl -OutFile $msi -UseBasicParsing
    $p = Start-Process msiexec -ArgumentList "/i `"$msi`" /qn /norestart" -Wait -PassThru
    if ($p.ExitCode -ne 0 -and $p.ExitCode -ne 3010) { throw "KKdeskt kurulumu hata verdi (kod $($p.ExitCode))." }
    $sure = 0
    while (-not (Test-Path $kk) -and $sure -lt 60) { Start-Sleep 2; $sure += 2 }
    if (-not (Test-Path $kk)) { throw "KKdeskt kurulum klasörü bulunamadı: $kk" }
    Start-Sleep 8
}

# 2) İsteğe bağlı Tailscale
$tsIp = ''
if ($Tailscale) {
    $ts = "$env:ProgramFiles\Tailscale\tailscale.exe"
    if (-not (Test-Path $ts)) {
        $tsMsi = Join-Path $env:TEMP 'tailscale.msi'
        Invoke-WebRequest -Uri 'https://pkgs.tailscale.com/stable/tailscale-setup-latest-amd64.msi' -OutFile $tsMsi -UseBasicParsing
        $q = Start-Process msiexec -ArgumentList "/i `"$tsMsi`" /qn /norestart" -Wait -PassThru
        if ($q.ExitCode -ne 0 -and $q.ExitCode -ne 3010) { throw "Tailscale kurulumu hata verdi (kod $($q.ExitCode))." }
        $sure = 0
        while (-not (Test-Path $ts) -and $sure -lt 60) { Start-Sleep 2; $sure += 2 }
        Start-Sleep 5
    }
    $ad = $Ad.Trim().ToLower()
    while ($ad -notmatch '^[a-z0-9][a-z0-9-]{0,40}$') { $ad = (Read-Host "Bilgisayar adı (ör. ofis-pc)").Trim().ToLower() }
    Write-Host "Tarayıcıda açılan Tailscale sayfasında giriş yapıp Connect'e basın."
    $is = Start-Job -ScriptBlock { param($t, $n) & $t up --unattended --hostname $n 2>&1 | ForEach-Object { "$_" } } -ArgumentList $ts, $ad
    $acildi = $false; $sure = 0
    while ($is.State -eq 'Running' -and $sure -lt 900) {
        Start-Sleep 2; $sure += 2
        $cikti = (Receive-Job $is -Keep) -join "`n"
        if (-not $acildi -and $cikti -match '(https://login\.tailscale\.com/\S+)') { Start-Process $Matches[1]; $acildi = $true }
    }
    Receive-Job $is | Out-Null
    $tsIp = (& $ts ip -4 | Select-Object -First 1)
}

# 3) Kalıcı parola
Write-Host ""
Write-Host "Bu bilgisayara bağlanırken sorulacak parolayı belirleyin (en az 8 karakter)." -ForegroundColor Cyan
Write-Host "Yazarken ekranda bir şey görünmez, bu normaldir."
do {
    $p1 = Read-Host "Parola" -AsSecureString
    $p2 = Read-Host "Parola (tekrar)" -AsSecureString
    $d1 = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($p1))
    $d2 = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($p2))
    $uygun = ($d1 -eq $d2) -and ($d1.Length -ge 8)
    if (-not $uygun) { Write-Host "Parolalar aynı değil ya da 8 karakterden kısa. Tekrar deneyin." -ForegroundColor Yellow }
} until ($uygun)
$sonuc = (& $kk --password $d1 | Out-String).Trim()
$d1 = $null; $d2 = $null
if ($sonuc -notmatch 'Done') { throw "Parola ayarlanamadı: $sonuc" }
& $kk --option direct-server Y | Out-Null
& $kk --option verification-method use-permanent-password | Out-Null
& $kk --option approve-mode password | Out-Null

# 4) Prize takılıyken uyku kapalı (başında kimse yokken bağlanılabilsin)
powercfg /change standby-timeout-ac 0
powercfg /change hibernate-timeout-ac 0

$id = (& $kk --get-id | Out-String).Trim()
Write-Host ""
Write-Host "==============================================" -ForegroundColor Green
Write-Host " KURULUM TAMAM" -ForegroundColor Green
Write-Host " Bu bilgisayarın numarası: $id" -ForegroundColor Green
if ($tsIp) { Write-Host " Tailscale IP: $tsIp" }
Write-Host "==============================================" -ForegroundColor Green
Write-Host "Diğerleri KKdeskt'te bu numarayı yazıp parolayla bağlanabilir."
Write-Host "Bu numarayı ekibe iletin."
Stop-Transcript | Out-Null
Read-Host "Kapatmak için Enter'a basın"

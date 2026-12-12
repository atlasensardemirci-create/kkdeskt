# KKdeskt kurulum betiği
# Bu bilgisayara Tailscale ve KKdeskt'i kurar, kalıcı parolayı ayarlar, bilgisayara ad verir.
# Çalıştırma: aynı klasördeki KKdeskt-Kur.cmd dosyasına çift tıklayın.
#   İsteğe bağlı: -Ad ofis-pc  (adı sormaz)   -UykuKapat  (uyku sorusunu sormadan kapatır)

param([string]$Ad = '', [switch]$UykuKapat)

$ErrorActionPreference = 'Stop'
$Surum = 'kkdeskt-son'
$MsiUrl = "https://github.com/atlasensardemirci-create/kkdeskt/releases/download/$Surum/KKdeskt-1.5.5-x86_64.msi"

function Baslik($m) { Write-Host ""; Write-Host "== $m ==" -ForegroundColor Cyan }

# Yönetici yetkisi
$yonetici = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $yonetici) {
    Write-Host "Yönetici yetkisi isteniyor..."
    $ek = ''
    if ($Ad) { $ek += " -Ad $Ad" }
    if ($UykuKapat) { $ek += ' -UykuKapat' }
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

Write-Host "KKdeskt kurulumu" -ForegroundColor Green
Write-Host "Bu betik: Tailscale'i kurar, KKdeskt'i kurar, kalıcı parolayı ayarlar."

# 1) Bilgisayar adı
Baslik "1/5 Bilgisayar adı"
Write-Host "Bağlanırken yazacağınız ad. Küçük harf, rakam ve tire kullanın (ör. ofis-muhasebe, santiye-pc)."
$ad = $Ad.Trim().ToLower()
while ($ad -notmatch '^[a-z0-9][a-z0-9-]{0,40}$') {
    $ad = (Read-Host "Bilgisayar adı").Trim().ToLower()
}
Write-Host "Bilgisayar adı: $ad"

# 2) Tailscale
Baslik "2/5 Tailscale"
$ts = "$env:ProgramFiles\Tailscale\tailscale.exe"
if (-not (Test-Path $ts)) {
    $tsMsi = Join-Path $env:TEMP 'tailscale.msi'
    Write-Host "Tailscale indiriliyor..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri 'https://pkgs.tailscale.com/stable/tailscale-setup-latest-amd64.msi' -OutFile $tsMsi -UseBasicParsing
    Write-Host "Tailscale kuruluyor..."
    $q = Start-Process msiexec -ArgumentList "/i `"$tsMsi`" /qn /norestart" -Wait -PassThru
    if ($q.ExitCode -ne 0 -and $q.ExitCode -ne 3010) { throw "Tailscale kurulumu hata verdi (kod $($q.ExitCode))." }
    $sure = 0
    while (-not (Test-Path $ts) -and $sure -lt 60) { Start-Sleep 2; $sure += 2 }
    Start-Sleep 5
}
if (-not (Test-Path $ts)) { throw "Tailscale kurulamadı." }
Write-Host "Tailscale'e giriş: tarayıcıda açılan sayfada ekibin Tailscale hesabıyla giriş yapın."
Write-Host "Tarayıcı açılmazsa aşağıda yazan adresi kopyalayıp tarayıcıya yapıştırın."
$urlDosya = Join-Path $env:PUBLIC 'kkdeskt-tailscale-giris.txt'
Remove-Item $urlDosya -ErrorAction SilentlyContinue
$is = Start-Job -ScriptBlock { param($t, $n) & $t up --unattended --hostname $n 2>&1 | ForEach-Object { "$_" } } -ArgumentList $ts, $ad
$acildi = $false; $sure = 0
while ($is.State -eq 'Running' -and $sure -lt 900) {
    Start-Sleep 2; $sure += 2
    $cikti = (Receive-Job $is -Keep) -join "`n"
    if (-not $acildi -and $cikti -match '(https://login\.tailscale\.com/\S+)') {
        $girisUrl = $Matches[1]
        Set-Content -Path $urlDosya -Value $girisUrl
        Write-Host "Giriş adresi: $girisUrl"
        Start-Process $girisUrl
        $acildi = $true
    }
}
Receive-Job $is | Out-Null
Remove-Item $urlDosya -ErrorAction SilentlyContinue
$tsIp = (& $ts ip -4 | Select-Object -First 1)
if (-not $tsIp) { throw "Tailscale girişi tamamlanmadı." }
Write-Host "Tailscale bağlandı: $tsIp" = (& $ts ip -4 | Select-Object -First 1)

# 3) KKdeskt
Baslik "3/5 KKdeskt"
$kk = "$env:ProgramFiles\KKdeskt\KKdeskt.exe"
$msi = Join-Path $env:TEMP 'KKdeskt.msi'
Write-Host "İndiriliyor..."
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest -Uri $MsiUrl -OutFile $msi -UseBasicParsing
Write-Host "Kuruluyor..."
$p = Start-Process msiexec -ArgumentList "/i `"$msi`" /qn /norestart" -Wait -PassThru
if ($p.ExitCode -ne 0 -and $p.ExitCode -ne 3010) { throw "KKdeskt kurulumu hata verdi (kod $($p.ExitCode))." }
$sure = 0
while (-not (Test-Path $kk) -and $sure -lt 60) { Start-Sleep 2; $sure += 2 }
if (-not (Test-Path $kk)) { throw "KKdeskt kurulum klasörü bulunamadı: $kk" }
Start-Sleep 8

# 4) Kalıcı parola
Baslik "4/5 Kalıcı parola"
Write-Host "Başında kimse yokken bu bilgisayara bu parolayla bağlanılacak. En az 8 karakter, güçlü bir parola seçin."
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
Write-Host "Sonuç: $sonuc"
& $kk --option direct-server Y | Out-Null
& $kk --option verification-method use-permanent-password | Out-Null
& $kk --option approve-mode password | Out-Null

# 5) Uyku modu
Baslik "5/5 Uyku modu"
if ($UykuKapat) { $cevap = 'E' } else { $cevap = Read-Host "Bilgisayar prize takılıyken hiç uyumasın mı? (E/H)" }
if ($cevap -match '^[eE]') {
    powercfg /change standby-timeout-ac 0
    powercfg /change hibernate-timeout-ac 0
    Write-Host "Prize takılıyken uyku kapatıldı."
}

$id = (& $kk --get-id | Out-String).Trim()
Baslik "Kurulum tamam"
Write-Host "Bilgisayar adı : $ad"
Write-Host "Tailscale IP   : $tsIp"
Write-Host "KKdeskt kimlik : $id"
Write-Host ""
Write-Host "Başka bir bilgisayardan bağlanmak için KKdeskt'te '$ad' (ya da $tsIp) yazıp parolayı girin."
Stop-Transcript | Out-Null
Read-Host "Kapatmak için Enter'a basın"

#!/usr/bin/env python3
"""KKdeskt markalama betigi.

RustDesk kaynagina derleme oncesinde KKdeskt adini, simgelerini ve varsayilan
ayarlarini uygular. Degisiklikler depoya islenmez, derleme sirasinda yapilir;
boylece RustDesk guncellemeleri cakismasiz alinir.

Kullanim (depo kokunden):  python kkdeskt/marka.py
"""
import pathlib
import shutil
import sys

KOK = pathlib.Path(__file__).resolve().parent.parent
SIMGE = KOK / "kkdeskt" / "simge"
AD = "KKdeskt"

# Kurulumdan sonra gecerli olan varsayilan ayarlar (kullanici sonradan degistirebilir).
VARSAYILAN = {
    # Tailscale agi icinde IP/ad ile dogrudan baglanti
    "direct-server": "Y",
    # Katilimsiz erisim: yalnizca kalici parola
    "verification-method": "use-permanent-password",
    # Gelen baglantiyi parola ile kabul et (karsida onay bekleme)
    "approve-mode": "password",
}


def degistir(yol, eski, yeni, adet=1):
    p = KOK / yol
    metin = p.read_text(encoding="utf-8")
    bulunan = metin.count(eski)
    if bulunan != adet:
        sys.exit(f"HATA: {yol} icinde '{eski[:60]}' {adet} kez beklenirken {bulunan} kez bulundu")
    p.write_text(metin.replace(eski, yeni), encoding="utf-8")
    print(f"  degisti: {yol}")


def kopyala(kaynak, hedef):
    (KOK / hedef).parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(SIMGE / kaynak, KOK / hedef)
    print(f"  simge: {hedef}")


def main():
    print("KKdeskt markalamasi uygulaniyor")

    # 1) Uygulama adi: pencere basligi, hizmet adi, kurulum klasoru, ayar klasoru
    degistir(
        "libs/hbb_common/src/config.rs",
        'APP_NAME: RwLock<String> = RwLock::new("RustDesk".to_owned());',
        f'APP_NAME: RwLock<String> = RwLock::new("{AD}".to_owned());',
    )

    # 2) Varsayilan ayarlar: program her acilista ozel istemci ayarlarindan once yukler
    satirlar = "".join(
        f'        s.insert("{k}".to_owned(), "{v}".to_owned());\n' for k, v in VARSAYILAN.items()
    )
    degistir(
        "src/common.rs",
        "pub fn load_custom_client() {\n",
        "pub fn load_custom_client() {\n"
        "    {\n"
        "        let mut s = config::DEFAULT_SETTINGS.write().unwrap();\n"
        f"{satirlar}"
        "    }\n",
    )

    # 3) Windows dosya bilgileri
    degistir(
        "flutter/windows/runner/Runner.rc",
        'VALUE "FileDescription", "RustDesk Remote Desktop" "\\0"',
        f'VALUE "FileDescription", "{AD} Uzak Erisim" "\\0"',
    )
    degistir(
        "flutter/windows/runner/Runner.rc",
        'VALUE "ProductName", "RustDesk" "\\0"',
        f'VALUE "ProductName", "{AD}" "\\0"',
    )

    # Tek dosyalik paketleyici (indirilen .exe) dosya bilgileri
    degistir("libs/portable/Cargo.toml", 'ProductName = "RustDesk"', f'ProductName = "{AD}"')
    degistir("libs/portable/Cargo.toml", 'OriginalFilename = "rustdesk.exe"', f'OriginalFilename = "{AD}.exe"')
    degistir(
        "libs/portable/Cargo.toml",
        'FileDescription = "RustDesk Remote Desktop"',
        f'FileDescription = "{AD} Uzak Erisim"',
    )

    # 4) Simgeler
    for hedef in ("res/icon.ico", "res/tray-icon.ico", "flutter/windows/runner/resources/app_icon.ico"):
        kopyala("icon.ico", hedef)
    kopyala("icon_1024.png", "res/icon.png")
    kopyala("icon_1024.png", "res/mac-icon.png")
    kopyala("icon_32.png", "res/32x32.png")
    kopyala("icon_64.png", "res/64x64.png")
    kopyala("icon_128.png", "res/128x128.png")
    kopyala("icon_256.png", "res/128x128@2x.png")
    kopyala("icon_256.png", "flutter/assets/icon.png")
    kopyala("icon.svg", "flutter/assets/icon.svg")
    kopyala("icon.svg", "res/logo.svg")
    kopyala("icon.svg", "res/scalable.svg")

    print("Tamam")


if __name__ == "__main__":
    main()

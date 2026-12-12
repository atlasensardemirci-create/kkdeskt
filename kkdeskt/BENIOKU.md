# KKdeskt

RustDesk tabanlı, ekibe özel uzak erişim programı. RustDesk'in lisansı (AGPL-3.0) gereği kaynak kodu açıktır.

## Nasıl çalışır
- `kkdeskt/marka.py` derleme sırasında adı (KKdeskt), simgeleri ve varsayılan ayarları uygular. RustDesk'in kendi dosyaları depoda değiştirilmez; bu yüzden RustDesk güncellemeleri çakışmasız alınır.
- `kkdeskt/simge/` simge dosyaları. `simge_uret.ps1` ile yeniden üretilir.
- `.github/workflows/kkdeskt-windows.yml` Windows derlemesi. GitHub'da Actions > "KKdeskt Windows" > Run workflow ile başlatılır. Çıktılar "kkdeskt-son" sürüm sayfasına yüklenir.

## Varsayılan ayarlar
- Doğrudan IP erişimi açık (Tailscale ağı içinde bilgisayar adıyla bağlanmak için)
- Yalnızca kalıcı parola (katılımsız erişim)
- Gelen bağlantı parolayla kabul edilir

## Kaldırılan iş akışları
RustDesk'in kendi CI, nightly, F-Droid vb. iş akışları bu kopyada gereksiz olduğu için silindi. RustDesk güncellemesi alınırken bu dosyalarda çakışma çıkarsa silinmiş hâlleri korunur.

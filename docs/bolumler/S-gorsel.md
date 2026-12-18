# S. Görsel Entegrasyon

**Dal:** `bolum/gorsel` · **GDD:** 13 (tamamı), 4 (gündüz/gece), 17.6

Önce oku: `docs/MIMARI.md` (özellikle Görsel sözleşmesi, Ayarlar, Sahiplik), `docs/ART-BIBLE.md` (tamamı), `docs/KARARLAR.md`, `docs/bolumler/PLAN-ASAMA7.md`.

Gerçek sprite'ları koordinatör PixelLab ile üretiyor ve `assets/` altına aynı adlarla koyacak; sen beklemeden çalış. Kendi denemelerin için testte kodla basit SpriteFrames üret ya da `scenes/effects/` içinde geçici renkli kareler kullan; `assets/` klasörüne yazma. U, W ve T aynı anda geliştiriliyor; T optimizasyon için zombi/birlik betiklerine dokunabilir, küçük commit'lerle çalış.

## Yapılacaklar
1. **Karakter animasyonları:** oyuncu, birlik (4 rol) ve zombi (5 tür: walker, runner, brute, spitter, denek0) sahnelerine `VisualComponent` ekle (`frames_path` sözleşmedeki yola). Durum → animasyon eşlemesi: yürüme/koşma hızına göre walk/run, iş (work), saldırı (attack), savunma (defend), yaralı (injured), vurulma (hit, kısa), ölüm (death; bittiğinde düğüm kaldırılsın, şimdi hemen kaldırılıyorsa ölüm animasyonu kadar beklet). Yön `face()`. Rol değişince (işçi → asker) birlik doğru kare dosyasına geçsin.
2. **Binalar:** `construction` (inşaat sürerken, ilerlemeye göre), `idle`, `damaged` (can %50 altı), `destroyed` (yıkılınca kısa süre enkaz), seviye 2-3 için `idle_2/idle_3`. İnşaat ve yıkımda kısa toz efekti (GDD 13.2).
3. **Parallax arka planlar:** 9 bölge için `environment/<bölge>/layer_<n>.png` katmanları (yoksa mevcut `region_background.gd` çizimi kalır). Katman sayısı kaliteye bağlı (düşük: 1, orta: 2, yüksek: hepsi).
4. **Gündüz/gece:** `CanvasModulate` ile gündüz → akşam → gece → şafak renk geçişi (Art Bible paleti, `DayNightManager.phase_progress()`); lamba/ateş/kule ışıkları `PointLight2D` (düşük kalitede kapalı, orta kalitede gölgesiz). Gece okunabilirliği: oyuncu ve etkileşim vurgusu kaybolmamalı.
5. **Efektler:** namlu ışığı (asker ateşi; mevcut çizgi izinin yanında), kan/vurulma, toz, kıvılcım, Spitter tükürüğü, Denek 0 kükremesi. Parçacık sayısı kaliteye bağlı. Düşük kalitede en aza in.
6. **Nesneler:** toplanabilir kaynaklar (6 tür), depolar, engeller (enkaz, köprü, kapı, barikat, kontrol noktası), araç (hurda/onarılmış), belge ve hikâye noktaları için `VisualComponent` (tek kare `idle`; toplanınca/temizlenince mevcut davranış).
7. **Piksel düzeni:** Art Bible 1: konumlar çizimde tam sayıya yuvarlansın (titreme olmasın), nearest filtre.
8. `tests/test_gorsel.gd`: her varlık sahnesinde VisualComponent ve doğru `frames_path`; kodla üretilen SpriteFrames ile durum → animasyon eşlemesi (yürü, saldır, yaralı, ölüm sonrası kaldırma); bina durumları; kaliteye göre katman/ışık/parçacık; gece rengi; kare dosyası yokken yer tutucunun görünür kaldığı.

## Kapsam dışı
Sprite üretimi (koordinatör), ses (U), menü (W), genel performans işleri (T; ama kendi eklediğin ışık ve parçacıkların kalite ayarı senin).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/S-gorsel-RAPOR.md` (her varlığın beklediği kare dosyası ve animasyon listesi, kare boyutu ve ayak hizası dahil: koordinatör üretimde bunu kullanacak), dal gönderildi. Cihazda denenmedi diye belirt.

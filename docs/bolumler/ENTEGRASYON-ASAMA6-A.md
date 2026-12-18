# Aşama 6, Dalga A entegrasyonu (M, N, O, P)

Dal: `entegrasyon/asama6-a` (main 7e18e74 + bolum/gorev + bolum/teknoloji + bolum/zombi2 + bolum/dunya2).

## Birleştirme
- `test_map.tscn` çakışması (N ve M'nin Systems düğümleri) iki taraf korunarak çözüldü. Systems: EconomyManager, QuestManager, ResearchManager.
- Çekirdek istekleri uygulandı:
  - `SaveManager.LOAD_ORDER`: story, research, vehicle, quests eklendi (story ve research bölgelerden önce, quests en sonda).
  - Görev tamamlanınca otomatik kayıt; `GameState.stats.quests_completed` sayacı.
  - `MIMARI.md`: `leyla_katildi` bayrağı, bina seviyesi/araştırma alanları, `research_manager`/`research_desks`/`quest_manager`/`vehicle` grupları, araç ve `RegionObstacle` ek alanları.

## Test
- `tools/check.sh`: TEMİZ. `tools/test.sh`: TOPLAM TEMİZ.
- Bot simülasyonu (10 gün, 6x hız): betik hatası yok.
  - Bölüm 1 görevi 1. gün başlıyor, 2. gün bitiyor; diyaloglar ve bayraklar geliyor.
  - Araştırma: masa kurulunca 5 araştırma bitti (ilk yardım, asker eğitimi, gelişmiş duvarlar, güçlendirilmiş kuleler, mühimmat verimliliği).
  - Bot 9. geceye kadar dayandı, 10. gecede (28 zombi) kaybetti. Aşama 5'teki gibi 7. günden sonra açık bölgelerde toplanacak kaynak bitiyor; yeni bölgelere araç/hikâye ile geçmek gerekiyor (bot bunu yapmıyor).
  - Uyarı: bot Araştırma Masası'nı köprüden önce kurunca metal bitti, Askerî bölge bir gün geç açıldı ve 5. gecede kaybetti. Masa erken oyunda metal için köprüyle yarışıyor.
  - Brute ve Spitter görülmedi: bölüm şartı (3 ve 5) Dalga B'nin hikâye içeriğiyle gelecek; şimdilik bölüm 2'de kalınıyor.
- Ekran görüntüleri (xvfb): beş yeni bölgenin arka planları ve kasabadaki araç yerleşimi doğru görünüyor.
- Cihazda denenmedi.

## Bilinen eksikler
- Bölüm 2-10 görevleri ve hikâye içeriği Q'da (Dalga B).
- "Kış Hazırlığı" yan görevi başlar başlamaz bitiyor: depoda zaten 40 yiyecek var. Q yer tutucuyu değiştirecek.
- Diyalog kutusu, görev ekranı, araştırma ekranı, araç hedef seçimi arayüzü R'de (Dalga B). Şimdilik diyaloglar ekranda görünmüyor.

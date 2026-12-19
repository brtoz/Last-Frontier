# B3. Performans ve Denge

**Dal:** `bolum/denge2` · **GDD:** 17.6, 4.3, 7.4

Önce oku:
- `docs/bolumler/PLAN-ASAMA9.md` (B3).
- `docs/MIMARI.md`: Sahiplik, Aşama 9 sözleşmesi, PerfQuality.
- `docs/KARARLAR.md` (37, 50, 54–65).
- Raporlar: `T-performans-RAPOR.md`, `Z-RAPOR.md`, `ENTEGRASYON-ASAMA8-B.md`, `ENTEGRASYON-ASAMA9-A.md`, `A1-RAPOR.md` … `A4-RAPOR.md`.

Aynı anda çalışan oturumlar:
- B1 (arayüz): `scripts/ui/`, `locale/`.
- B2 (ara sahne): `scripts/story/cutscene*`.

## Yapılacaklar
1. **Bölgesel yükleme** (GDD 17.6):
   - Oyuncudan uzak bölgelerin işlem ve görsel yükü kapatılır, yaklaşınca açılır:
     - Görünmezlik.
     - `process_mode`.
     - Parçacık ve ışıklar.
     - Gerekiyorsa karşılaşma ve pickup düşünme.
   - Kayıt davranışı değişmemeli: kaydedilecek düğümler ağaçta kalır, yalnızca işlem durur.
   - Gece savunması, araç yolculuğu ve hikâye noktaları etkilenmemeli.
   - Ölçüm: önce/sonra `tools/bench/` sahnesiyle; kare süresi ve etkin düğüm sayısı raporlanır.
   - `scripts/world/region_manager.gd` ve `region.gd` koordinatörün dosyalarıdır. Değişiklik bu görev için izinli; en küçük tut ve raporla.
2. **Denge** (bot):
   - `tools/sim/sim_story.gd` ve `tools/sim/sim_denge.gd`.
   - Bot stoğu doğrudan doldurduğu için ekonomi ölçülmüyor. Kaynakları doldurmayan bir "ekonomi" kipi ekle (ör. `economy=1` argümanı):
     - Çanta ve teslim.
     - Atölye ve jeneratör üretimi.
     - İlaç ve enfeksiyon.
   - Yollar:
     - Varsayılan.
     - Zorla + teslim.
     - Yardım + `final_day=12`.
     - Ekonomi kipiyle varsayılan.
   - Her yol en az 2 tohumla koşulur.
   - Bakılacaklar:
     - Geniş duvarlarla (−640/700) gece kayıpları (KARARLAR 64).
     - Enfeksiyon ölümleri.
     - Moral kademelerinin süresi.
     - Hava sıklığı.
     - Nüfus sınırının hikâyeyi yavaşlatıp yavaşlatmadığı.
     - Kaynak darlığı.
   - Hedefler:
     - Ölüm sayısı 1.0.0'dan (varsayılan yolda 15) belirgin kötü olmamalı.
     - Ekonomi kipinde oyun kazanılabilir olmalı.
     - Enfeksiyon ve moral fark edilir ama cezalandırıcı olmamalı.
   - Ayarlar `data/` sayılarıyla yapılır. Her değişikliğin önce/sonra değerleri tabloda verilir.
3. **Bilinen sorun:** bazı bot koşularında çıkışta segfault görüldü. Koordinatör Karargâh çıkış hatasını düzeltti; tekrar ederse kaynağını bul.
4. `tests/test_denge2.gd`:
   - Bölgesel yükleme uzak bölgeyi uyutuyor, yaklaşınca uyandırıyor.
   - Kaydedilecek düğümler korunuyor.
   - Gece ve hikâye noktası etkilenmiyor.
   - Denge değerleri beklenen aralıkta.

## Sahiplik
`scripts/perf/`, `tools/bench/`, `scenes/bench/`, `tools/sim/` (ekonomi kipi), `data/` (yalnız sayılar).

İstisna: `scripts/world/region_manager.gd` ve `region.gd` (bölgesel yükleme). Ayrıca bulunan davranış hatasının düzeltilmesi; raporda yazılır.

## Kurallar
- Bot için: `override.cfg` + `tools/sim/sim_story.gd`. Bittiğinde `override.cfg`'yi sil.
- `test.sh`'yi asla `override.cfg` varken çalıştırma.

## Bitti ölçütü
- `tools/check.sh` ve `tools/test.sh` TEMİZ.
- `docs/bolumler/B3-RAPOR.md` yazıldı (sim tabloları, "onay bekleyen kararlar").
- Dal gönderildi.
- Raporda cihazda denenmediği belirtildi.

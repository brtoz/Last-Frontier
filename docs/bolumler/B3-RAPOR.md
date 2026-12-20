# B3. Performans ve Denge: Rapor

B3 oturumu bölgesel yüklemeyi, bench ölçümünü, botun ekonomi kipini ve `test_denge2`'yi yaptı (`bolum/denge2`, iki commit). Haftalık kullanım sınırına takılınca bot ve bench koşularını, raporu ve son doğrulamayı koordinatör yaptı (entegrasyon dalı `entegrasyon/asama9-b`). Cihazda denenmedi.

## Yapılanlar
- **Bölgesel yükleme (GDD 17.6):** uzak bölgeler ve bölge içindeki uzak parçalar uyutulur: görünmezlik, `process_mode`, parçacık ve ışık. Araçla ışınlanınca hedef hemen yenilenir. Kaydedilecek düğümler ağaçta kalır. Değişen dosyalar `scripts/world/region.gd` (+35) ve `region_manager.gd` (+24); ikisi de koordinatörün dosyası, görev için izinliydi.
- **Bench:** `scripts/perf/bench.gd` ve `tools/bench/run_bench.sh` içinde `SCENARIO=night|explore`, `REGIONS=chunk|region|off` ve etkin düğüm ölçümü.
- **Bot:**
  - `economy=1` kipi: kaynak doldurulmaz. Bot çantayla toplar ve teslim eder, sırayla bina kurar, atölye ve jeneratör üretimi işler.
  - `tools/sim/run_sim.sh`: botu projenin geçici bir kopyasında çalıştırır, depoya `override.cfg` yazmaz. Bu sayede koşular paralel gider ve `test.sh` ile çakışmaz.
  - `sim_denge.gd`'ye enfeksiyon, moral kademe süresi, hava, nüfus ve kıtlık sayaçları eklendi (`DENGE_SONUC`, `GECE_OZET`, `GUN_OZET`).
- **Test:** `tests/test_denge2.gd`: uzak bölge uyuyor, yaklaşınca uyanıyor; kayıtlı düğümler korunuyor; gece ve hikâye noktası etkilenmiyor.

## Bench (ekransız, 20 sn)
| Senaryo | Etkin düğüm (ort.) | process (ms) | physics (ms) | Görünür öğe |
|---|---|---|---|---|
| Keşif, bölgesel yükleme kapalı | 3170 | 4.34 | 2.75 | 1696 |
| Keşif, parça düzeyinde (`chunk`) | 899 | 1.99 | 1.82 | 736 |
| Gece, `chunk` | 1356 | 3.02 | 4.93 | 1049 |

- Keşifte etkin düğüm sayısı %72, process süresi %54 azaldı.
- Ekransız kare süresi kare sınırında (145 fps) olduğu için kare süresinde fark görünmüyor. Cihazdaki etkiyi ölçmek için cihaz testi gerekli.

## Bot denemeleri (koordinatör, entegre dal)
Stoğun doldurulduğu yollar:

| Yol | Tohum | Sonuç | Gün | Ölüm | Enfekte / ölen | Hava (yağmur/sis günü) |
|---|---|---|---|---|---|---|
| Varsayılan | 1 | Yeni Şafak | 9 | 1 | 5 / 0 | 0 / 1 |
| Varsayılan | 2 | Yeni Şafak | 8 | 1 | 6 / 0 | 1 / 0 |
| Zorla + teslim | 1 | Kapalı Kapılar | 9 | 0 | 0 / 0 | 0 / 0 |
| Zorla + teslim | 2 | Kapalı Kapılar | 11 | 0 | 6 / 0 | 1 / 1 |
| Yardım, `final_day=12` | 1 | Yeni Şafak | 12 | 0 | 19 / 0 | 2 / 1 |
| Yardım, `final_day=12` | 2 | Yeni Şafak | 12 | 1 | 30 / 0 | 1 / 2 |

Bu yollarda:
- **Ölüm:** 0–1. 1.0.0'da varsayılan yolda 15'ti; geniş duvarlar (−640/700) gece kayıplarını artırmadı.
- **Enfeksiyon:** enfeksiyon kapan oluyor ama kimse ölmüyor, çünkü stokta ilaç hep var.
- **Moral:** neredeyse tüm oyun "yüksek" kademede (yaklaşık 2200–3200 sn yüksek, 12 sn normal). Kaynak bol olduğu için moral bu yollarda bir şey ölçmüyor.
- **Hava:** yağmur ve sis, oyunun gününe göre 1–3 gün. Beklenen sıklıkta.
- **Nüfus sınırı:** sınır 24'teyken toplam 312 kez kurtarma atlandı, ama hikâye gecikmedi.
- `SCRIPT ERROR` hiç yok. Çıkışta segfault yok.

Ekonomi kipi (`economy=1`):

| Deneme | Tohum | Sonuç |
|---|---|---|
| Asıl kurma sırası | 1 | Bölüm 4. 6. gece (dalga 18) 11 birlik öldü, 7. gece kalanlar. Gün 31'e kadar nüfus 0. |
| Asıl kurma sırası | 2 | Bölüm 4, 17. günde nüfus 0. |
| Mühimmat Atölyesi Depo'dan hemen sonra | 1, 2 | Bölüm 4, 6. gecede tüm birlikler öldü. |

**Bulgu:** ekonomi kipinde bot kazanamıyor.
- Mühimmat 4.–6. günde bitiyor. Gece başına zombi başına yaklaşık 4 atış gidiyor; 5. gece 15 zombi için 64 mermi harcandı.
- Başlangıç bölgesinde mühimmat yok. Mühimmat Atölyesi metal başına 5 mermi veriyor, ama metal stoğu 0–5'te kalıyor.
- Bir duvar daha 1. gece 300'den 0'a iniyor.
- Bot kusursuz oynamıyor (kaynak bölgelerine geç gidiyor). Ama gerçek oyuncu da aynı sayılarla oynayacak ve ekonomi 1.0.0'dan beri hiç ölçülmedi: Z oturumunun denemeleri de stoğu dolduruyordu.

## Onay bekleyen kararlar
1. **Ekonomi denge ayarı.** B3 oturumunun yerelde denediği ama göndermediği öneriler:
   - Mühimmat Atölyesi metal başına 5 → 8 mermi.
   - Mühimmat Atölyesi ve Mühendislik Atölyesi'nin metal bedeli 6 → 4.
   - Yüksek moral eşiği 75 → 85, çünkü moral hep yüksek kalıyor.

   Diğer seçenekler: başlangıç mühimmatı 80 → 120, başlangıçta biraz metal, başlangıç bölgesine mühimmat ya da metal sandığı. Hiçbiri doğrulanmadı; seçilen değişiklik ekonomi kipiyle yeniden denenmeli.
2. **Bölgesel yükleme varsayılanı** parça düzeyi (`chunk`). Cihazda sorun çıkarsa `region` ya da `off` seçilebilir.

## Bilinen eksikler
- Cihazda denenmedi. Bench ekransız ölçüldü.
- Ekonomi kipinde kazanılabilirlik doğrulanamadı (yukarıda).
- B3'ün yereldeki veri ve bot sırası değişiklikleri dala gönderilmedi. Karar 1 onaylanırsa koordinatör yeniden uygular.

## Çekirdek değişiklik istekleri
Yok.

## Ek: 1.1.0 öncesi denge ölçümleri (koordinatör)

Yerleşim genişletildikten ve görseller yenilendikten sonra yapılan bot koşularının özeti. Hepsinde betik hatası yok.

### Final gecesi
- Final dalgası 45 zombi, dört grup, iki yönden. Dalga sabaha kadar temizlenemezse ertesi gece yinelenir.
- Stok dolu koşularda (eski ve yeni yerleşim, beşer tohum) her finalde en az bir duvar 50–95 saniyede yıkıldı; iki yerleşimde de beş koşunun birinde yerleşim tamamen yok oldu. Yerleşimin genişlemesi sonucu değiştirmedi.
- **Uygulanan ayar:** `final_brute_ratio` 0,2 → 0,12 (9 yerine 5 Brute). Beş tohumda finale ulaşan dört koşunun üçünde duvar ayakta kaldı, final gecesi kaybı en çok 2.
- Örnek küçük (ayar başına beş koşu) ve aynı tohum koşudan koşuya farklı sonuç veriyor.

### Açık kalanlar
- **Sıradan geceler:** geç dönemde sıradan bir dalga da iki duvarı birden yıkıp yerleşimi bitirebiliyor (bir koşuda 9. gece, 31 zombi, 19 kayıp). Brute'un bina hasarı (14 × 4, 2,2 sn'de bir) duvar canına (en çok 1287) göre yüksek.
- **Ekonomi kipi:** bot kendi kaynağıyla finale varamıyor. Karargâh yükseltilmeden nüfus 10'da kalıyor; yükseltilince 16'ya çıkıyor ama mermi 7–10. günlerde bitiyor ve metal sıfıra yakın kalıyor. Denenen ayarlar (mühimmat atölyesi 8 mermi, atölye metal bedeli 4, yüksek moral eşiği 85, başlangıçta hurda yığını, Kasaba ve Orman çarpanı 1,5, Metal Atölyesi parti işi 20) tek başına yetmedi.
- **Bot notu:** bot oyuncunun canını sürekli doldurduğu için birlikler bitse de oyun "kaybedildi" demiyor; bu oyunun değil botun davranışı.

### Sıradan gecelerdeki çöküş (uygulanan ayar)
- **Bulgu:** stok dolu koşularda (final 14. günde, 4 tohum) kayıpların 79'da 74'ü yerleşimin içinde ve 56'sı asker; öldürenler Runner (39) ve Brute (32). Bir duvar yıkılınca içeri giren zombiler askerleri yakın mesafede öldürüyor, sonraki geceler tutulamıyor. Dört koşunun ikisi kaybedildi.
- **Yalnız Brute bina çarpanı 4 → 2,5:** duvar yıkılan gece sayısı azaldı (13 gecede 5–8 yerine 1–5) ama yine dört koşunun ikisi kaybedildi.
- **Uygulanan:** Brute `building_damage_mult` 4 → 2,5 ve duvar `max_health` 300 → 400 (seviye ve araştırma çarpanlarıyla en çok ~2060). Altı tohumun altısı finale ulaştı; sıradan gecelerde kayıp 0–3, duvar yıkılan gece 1–3, toplam kayıp 2–14.
- Örnek küçük (altı koşu) ve bot stok dolu oynuyor; gerçek oyuncuda sonuç farklı olabilir.

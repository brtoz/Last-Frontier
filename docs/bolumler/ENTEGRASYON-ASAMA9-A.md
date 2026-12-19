# Entegrasyon: Aşama 9 Dalga A

Dal: `entegrasyon/asama9-a` (main + A4 `bolum/hava-gizli`, A3 `bolum/oyuncu2`, A2 `bolum/binalar2`, A1 `bolum/moral-saglik`).

## Birleştirme
- Tek çakışma: `scenes/world/test_map.tscn` başlığı (`load_steps`). Gerçek kaynak sayısıyla çözüldü.
- `unit_manager.gd`: A1 ve A2'nin değişiklikleri sorunsuz birleşti.

## Koordinatör düzeltmeleri
1. **Çanta yerleşim sınırı:** A3 sınırı ±350 olarak sabit yazmıştı. A2 duvarları -640/700'e taşıdı. `PlayerBag.settlement_bounds()` artık sahnedeki duvar inşa noktalarından okuyor. Nokta yoksa eski yarı genişliği kullanıyor.
2. **Karargâh çıkış hatası:** `Headquarters.sync_level` ertelenmiş çağrısı çıkışta silinmiş `Settlement` autoload'una ulaşıyordu. Bu bir SCRIPT ERROR veriyor ve bir koşuda çıkışta segfault'a yol açıyordu. Artık autoload düğümü kökten güvenli biçimde alınıyor.
3. **Bot sürücüsü (`tools/sim/sim_story.gd`):**
   - Nüfus sınırı doluyken kurtarılamayan hayatta kalanı atlıyor. Önce aynı kişiye binlerce kez dokunup takılıyordu ve hikâye 4 gün gecikiyordu.
   - Karargâh'ı da yükseltiyor.
   - Kışla'yı zaten her boş noktayla birlikte kuruyor.

4. **Çeviriler:** A4'ün 35 yeni metni (3 arayüz, 32 içerik) eklendi. Kaynak A4 raporundaki öneriler; 4 gizli belge gövdesini koordinatör çevirdi. "Depo" sözlüğe göre "depot" kullanıldı.
5. **Çıkışta ses kaynağı:** "2 resources still in use at exit" bu dalda her `check.sh` koşusunda çıkmaya başladı. Neden, menü müziğinin çıkışta ses iş parçacığında kalması. `AudioManager._exit_tree` bekleme süresi 60 → 200 ms yapıldı; 5/5 koşu TEMİZ.

## Doğrulama
- `tools/check.sh`: TEMİZ (5/5).
- `tools/test.sh`: TOPLAM TEMİZ (test_dil_* dahil).
- Bot (bu dalda, düzeltmelerden sonra). 1.0.0 referansı: varsayılan yol 9. gün, 15 ölüm.

| Yol | Sonuç | Gün | Ölüm |
|---|---|---|---|
| Varsayılan (`days=30`) | Yeni Şafak | 8 | 4 |
| Zorla + teslim | Kapalı Kapılar | 10 | 0 |
| Yardım, `final_day=12` | Yeni Şafak | 12 | 0 |

Not: Bot stoğu doğrudan doldurduğu için çanta, kaynak baskısı ve atölye üretimi botta ölçülmüyor. Denge B3'te ve cihazda değerlendirilecek.

## Ekran görüntüleri (bölümlerin)
- `art/onizleme/oyun_ici/a2_{gunduz,gece}_{sol,sag}.png`: yeni binalar.
- `art/onizleme/hava_gizli/oyun_ici/a4_*.png`: yağmur, sis, gizli odalar.
- `docs/bolumler/A3-ekran/*.png`: koşu halkası ve çanta.

## B1'e kalanlar
A1, A3 ve A4 raporlarında listelendi:
- HUD'da moral, hava ve hava tahmini, nüfus.
- Enfeksiyon uyarısı bildirimi (`unit_infection_warning`).
- Eşlik düğmesi (`UnitManager.set_escort`).
- Enfekte listesi.
- Ekipman sayfası.
- Dalga yönü (`WaveManager.next_wave_sides`, Telsiz Yükselticisi).
- Game Over'da görev satırı.
- Çeviri kontrolü.

## Onay bekleyen kararlar
Bölüm raporlarından özet: `A1-RAPOR.md` (10), `A2-RAPOR.md` (7), `A3-RAPOR.md` (10), `A4-RAPOR.md` (7). Öne çıkanlar kullanıcıya soruldu.

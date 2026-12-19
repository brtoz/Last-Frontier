# B1. Arayüz 4 ve Çeviri

**Dal:** `bolum/arayuz4` · **GDD:** 15.1, 15.2, 5.4

Önce oku:
- `docs/bolumler/PLAN-ASAMA9.md` (B1).
- `docs/MIMARI.md`: Aşama 9 sözleşmesi, Sahiplik, Yerelleştirme.
- `docs/KARARLAR.md` (56–65).
- Raporlar: `ENTEGRASYON-ASAMA9-A.md`, `A1-RAPOR.md`, `A2-RAPOR.md`, `A3-RAPOR.md`, `A4-RAPOR.md`. "Diğer bölümlerin bilmesi gerekenler" ve "B1'e kalanlar" bölümlerine bak.
- Eski arayüz raporları: `X1-RAPOR.md`, `Y1-RAPOR.md`.

Aynı anda çalışan oturumlar:
- B2 (ara sahneler, ses kayıtları): `scripts/story/cutscene*`, `scenes/story/`.
- B3 (performans, denge): `scripts/perf/`, `data/` sayıları.

## Yapılacaklar
1. **HUD** (X1 tarzında, 640x360'a sığmalı, güvenli alana uymalı):
   - Moral simgesi ve kademesi (`Settlement.morale_tier`, `morale_changed`).
   - Bugünün havası ve yarının tahmini (`Weather.current/forecast`).
   - Nüfus/sınır (`Settlement.population()` / `population_cap()`).
   - Telsiz Yükselticisi varsa gece dalgasının yönü (`WaveManager.next_wave_sides()`, `Equipment.has(&"telsiz_yukseltici")`).
   - HUD kalabalıklaşmasın. Gerekirse simge + kısa sayı, ayrıntı yönetim ekranında.
2. **Bildirimler:** enfeksiyon (`unit_infected`, `unit_infection_warning`: "X yarın ölecek, ilaç gerekli"), ekipman bulundu (`equipment_found`), gizli oda (`secret_found`), nüfus sınırı doldu. Mevcut bildirim/istem yolu kullanılır.
3. **Yönetim ekranı:**
   - Moral ayrıntısı ve son olaylar (`Settlement.recent`; `reason` için `tr()`).
   - Enfekte birlikler ve kalan gün.
   - Yeni binaların üretim ve jeneratör durumu.
   - Askerler için "Eşlik" aç/kapa (`UnitManager.set_escort`, en çok 2).
   - Nüfus ve Karargâh seviyesi.
4. **Ekipman sayfası:** yönetim ekranında yeni bir sekme.
   - Bulunanlar: simge, ad, açıklama.
   - Bulunmayanlar: "?".
   - `Equipment.catalog()`, simgeler `assets/ui/equipment/`.
5. **Game Over ve sonsöz ekranı:** "Tamamlanan görevler: N" satırı (GDD 5.4). Sayı görev yöneticisinden okunur.
6. **İpuçları:** moral, enfeksiyon, çanta, hava, gizli oda ve nüfus için tek seferlik ipuçları (X1 ipucu sistemi, `Settings.hints`). A3'ün dokunmatik göstergedeki çanta ipucunu bu sisteme taşı ya da olduğu gibi bırak; seçimini raporla.
7. **Çeviri:**
   - Bütün yeni arayüz metinleri `locale/en_ui.po`'ya girer.
   - A1, A2 ve A3'ün eklediği ama çevrilmemiş veri metinleri varsa `en_content.po`'ya girer.
   - `locale/SOZLUK.md`'ye uyulur.
   - B2'nin metinlerini B2 kendisi çevirir.
   - `.po` dosyalarına yeni girdileri dosya sonuna, `# --- B1 ---` başlığı altında ekle.
8. `tests/test_arayuz4.gd`:
   - HUD öğeleri sinyallerle güncelleniyor.
   - Eşlik düğmesi sınırı koruyor.
   - Ekipman sayfası "?" ve bulunan durumunu gösteriyor.
   - Görev satırı var.
   - Bildirimler çıkıyor.
   - İngilizcede taşma yok (Y1 denetim yöntemi).

## Sahiplik
`scripts/ui/` (menu dahil, touch_controls hariç), `scenes/ui/`, `assets/ui/`, `locale/en_ui.po`, `locale/en_content.po`.

İstisna: yalnız okuma API'si gerekiyorsa diğer bölümlerde en küçük ekleme yapılır ve raporlanır.

## Kurallar
- Ekran görüntüsü (xvfb, 1280x720, TR ve EN): HUD gündüz ve yağmurda, yönetim ekranı moral ve enfekte listesi, Ekipman sayfası, Game Over.
- `override.cfg` ile `test.sh` asla birlikte çalıştırılmaz.

## Bitti ölçütü
- `tools/check.sh` ve `tools/test.sh` TEMİZ.
- `docs/bolumler/B1-RAPOR.md` yazıldı.
- Dal gönderildi.
- Raporda cihazda denenmediği belirtildi.

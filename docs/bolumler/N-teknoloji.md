# N. Teknoloji Ağacı ve Bina Geliştirme

**Dal:** `bolum/teknoloji` · **GDD:** 10, 8.3, 7.3 (araştırma maliyeti)

Önce oku: `docs/MIMARI.md` (özellikle Teknoloji sözleşmesi), `docs/KARARLAR.md` (26), `docs/bolumler/PLAN-ASAMA6.md`, raporlar `B-insa-RAPOR.md`, `I-ekonomi-RAPOR.md`, `J-birlik2-RAPOR.md`, `C-zombi-RAPOR.md`.

M, O ve P aynı anda geliştiriliyor; onların dosyalarına dokunma. Araştırma ekranını ve geliştirme ekranını R (Dalga B) yazacak. Sen sistemi ve verileri kur, arayüz için açık bir API bırak.

## Yapılacaklar
1. **Araştırma Masası** binası (BuildSite; ön şart Mühendislik Atölyesi). `test_map` → `BuildSites`'a bir nokta ekle (boş yer: x ≈ -180 ya da 220).
2. **Araştırma:** `ResearchData` (`data/research/`): `id`, `branch`, `title`, `description`, `cost`, `work_required`, `prerequisites` (başka araştırmalar), `required_flags` (görev/bölgeyle açılanlar), `effects` ({`TechManager` anahtarı: çarpan}), isteğe bağlı `unlocks_building`. `ResearchManager` (`scenes/systems/research_manager.tscn`, `Systems` altında; grup `research_manager`):
   - `can_start(id)`, `start(id)` (kaynağı öder, Masa'da `Job.Type.RESEARCH` işi açar (tür hazır; işçi/mühendisin aldığı türlere eklemek `scripts/ai/units/` istisnana girer; öncelik PRODUCE'dan önce)), `active()`, `is_done(id)`, `available()`.
   - Tek seferde bir araştırma; gündüz işçi ya da mühendis çalışır, mühendis 2 kat hızlı.
   - Bitince etkileri `TechManager`'a yazar, `research_completed` yayar.
3. **Ağaç** (GDD 10): 5 dal (Savunma, Üretim, Sağlık, Mühendislik, Askerî), dal başına 3-4 araştırma; MIMARI'deki anahtarları kullan. Örnek: Gelişmiş Duvarlar (`wall_health` ×1.5), Verimli Üretim (`production_speed` ×1.25), İlaç Üretimi (Hastane'de ilaç üretimini açar), Mühimmat Verimliliği (`ammo_per_shot`), Jeneratör (`build_speed`/`production_speed`, yakıt harcar: varsa).
4. **Etkileri bağla:** MIMARI listesindeki her anahtarın mevcut sistemde okunması. Binalar ve üretim senin klasöründe; birlikler (`soldier_damage`, `heal_rate`, `repair_speed`, `ammo_per_shot`) ve ekonomi (`storage_capacity`) için en küçük ekleme (istisna izni var). `tower_range` için kule senin. `vehicle_fuel_cost`'u P okuyacak, sana düşmez.
5. **Bina seviyeleri** (GDD 8.3): Duvar, Kule, Depo, üretim binaları için 2-3 seviye. Seviye başına can/kapasite/üretim artışı, maliyet ve iş; yükseltme `BuildSite` üzerinden "Geliştir" etkileşimiyle (işçi BUILD işi). `building_upgraded` sinyali; seviye kayda girer (BuildSite verisi).
6. **Kayıt:** tamamlanan araştırmalar ve aktif araştırmanın ilerlemesi (kimlik `research`); yüklenince `TechManager.clear()` ve etkileri yeniden uygula. `LOAD_ORDER` güncellemesini koordinatör yapar.
7. `tests/test_teknoloji.gd`: araştırma başlatma (maliyet, ön şart, bayrak şartı), ilerleme ve bitiş, etkilerin `TechManager`'a ve okuyan sistemlere yansıması (en az duvar canı, üretim hızı, iyileşme), bina yükseltme ve seviye kaydı, araştırma kaydı/yüklemesi. Mevcut testler geçmeye devam etmeli.

## Kapsam dışı
Araştırma ve geliştirme ekranları (R), Kışla/asker yetiştirme (GDD'de var ama bu aşamada yok).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/N-teknoloji-RAPOR.md`, dal gönderildi.

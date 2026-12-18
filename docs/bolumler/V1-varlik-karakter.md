# V1. Varlık: Karakterler

**Dal:** `bolum/varlik-karakter` · **GDD:** 13.1, 13.3

Önce oku: `docs/ART-BIBLE.md` (1-6, 9), `docs/bolumler/S-gorsel-RAPOR.md`, `docs/pixelbolt/karakter.md` (tasarım tarifleri; PixelLab dönemi istemlerini tasarım notu olarak kullan), `docs/KARARLAR.md` (39-43), `docs/HIKAYE.md` (karakter görünüşleri için).

## Yapılacaklar
1. **Ortak iskelet:** Pixelbolt `hero` (ve gerekirse `hero-sword`) poz kaynağından başla (`pixelbolt compile --preset hero --expand`); motion şablonları idle/walk/run/attack/hurt verir. Eksik animasyonları (death, interact, work, defend, injured, zombi hit) poz olarak ekle. Kare 48x48 (Brute ve Denek 0 64x64); gövde boyları `docs/pixelbolt/karakter.md` tablosunda.
2. **Oyuncu** `characters/player`: idle, walk, run, interact, injured, death.
3. **Birlikler** `units/worker|soldier|doctor|engineer`: aynı iskelet, farklı ekipman ve renk (işçi: kahverengi giysi + sarı baret + balta/çekiç; asker: mavi-gri üniforma + kask + tüfek; doktor: kirli beyaz önlük + kırmızı haç + çanta; mühendis: turuncu tulum + gözlük + İngiliz anahtarı). idle, walk, work, attack, defend, injured, death.
4. **Zombiler** `zombies/walker|runner|brute|spitter|denek0`: kambur, sallanan duruş; tür başına siluet farkı (Runner ince ve öne eğik, Brute iri, Spitter şişkin boğaz, Denek 0 deneysel, farklı ve tehditkâr). Animasyon listesi S raporunda (Walker ve Spitter'da run yok). Vuruş karesi Art Bible 5.
5. Siluet okunabilirliği: 640x360 ekranda oyuncu, birlik ve zombi bir bakışta ayrılmalı (Art Bible 3.3). Oyunda gece rengi altında da kontrol et.

## Ortak kurallar (V1, V2, V3)
- **Araç:** yalnızca Pixelbolt (`npx -y pixelbolt@latest ...`, Node 22 var, anahtar gerekmez). Önce `pixelbolt help`, `pixelbolt help guide`, kendi alanının konusunu (`help poses`, `help presets`, `help scenes`, `help autotile`) oku. Yapay zekâ görsel servisi kullanma (ElevenLabs/PixelLab yok, KARARLAR 43).
- **Renk:** serbest renkler (48 renklik palete eşleme YOK, KARARLAR 43). Yine de Art Bible'daki renk kimlikleri geçerli: oyuncunun turuncu atkısı, zombilerde soğuk soluk ten ve sıcak parlak kumaş olmaması, binalarda yeşil olmaması, pencerelerde lamba sarısı, uzak katmanlar açık ve düşük kontrastlı. Anti-aliasing ve yarı saydam piksel yok (alfa 0/255).
- **Sözleşme:** dosya yolları, kare boyutları, animasyon adları ve ayak hizası `docs/bolumler/S-gorsel-RAPOR.md` → "Koordinatör için: beklenen kare dosyaları" bölümünde. Kare sayısı, FPS ve döngü `docs/ART-BIBLE.md` bölüm 5. Her kare dosyası `assets/<kat>/<id>/<id>_frames.tres` (`SpriteFrames`), PNG'si aynı klasörde, `res://` yolları doğru. Çizimler sağa bakar; karenin son satırı ayak/taban; gövde yatayda ortada. Bir karakterin bütün animasyonlarında kare boyutu aynı.
- **Tarifler saklanır (GDD 20.4):** her varlığın Pixelbolt kaynağı (pose/recipe JSON) `art/pixelbolt/<kat>/<id>.json` altında; tek komutla yeniden üretilebilmeli (`tools/art/build_<alan>.sh`). Üretim sonucu `docs/pixelbolt/URETIM-KAYDI.md`'ye (kendi bölümüne) yazılır.
- **Deneme:** S'nin kodu henüz main'de değil. Oyunda görmek için `git fetch origin 'refs/heads/bolum/gorsel:refs/remotes/origin/bolum/gorsel'` ve yerelde ayrı bir dalda birleştirip xvfb ile ekran görüntüsü al; bu birleştirmeyi **gönderme**. Senin dalın yalnızca `assets/`, `art/`, `tools/art/`, `docs/` ve testini içerir; oyun koduna dokunma (gerekirse raporda iste).
- **Test:** `tests/test_varlik_<alan>.gd`: beklenen her `.tres` yükleniyor, `SpriteFrames`, gereken animasyonlar var, kare sayısı/FPS/döngü Art Bible ile aynı, her karenin boyutu doğru, son satırda dolu piksel var (ayak/taban), yarı saydam piksel yok. `tools/check.sh` ve `tools/test.sh` TEMİZ.
- **Bütçe (Art Bible 9):** tek doku ≤ 1024x1024; karakter başına ≤ 8 animasyon × 8 kare.
- **Önizleme:** her varlık için büyütülmüş PNG/GIF önizlemeleri `art/onizleme/<kat>/` altına koy (8x, koyu gri arka plan). İlk varlığın (V1: oyuncu, V2: depo, V3: orman katmanları) önizlemesi hazır olunca koordinatöre `send_message` ile kısa haber ver ve **beklemeden devam et**.
- Diğer iki varlık oturumu aynı anda çalışıyor; klasörler ayrı olduğu için çakışma yok. `docs/pixelbolt/URETIM-KAYDI.md`'de yalnızca kendi bölümünü düzenle.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ; rapor `docs/bolumler/<V>-RAPOR.md` (her varlık, animasyonlar, boyutlar, önizleme yolları, yeniden üretim komutu, varsa sapmalar ve "onay bekleyen kararlar"); oyun içi ekran görüntüleri (bolum/gorsel ile yerel birleştirmede) raporda anlatılır; dal gönderildi. Cihazda denenmedi diye belirt.

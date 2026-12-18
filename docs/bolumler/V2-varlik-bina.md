# V2. Varlık: Binalar ve Nesneler

**Dal:** `bolum/varlik-bina` · **GDD:** 13.2

Önce oku: `docs/ART-BIBLE.md` (1-3, 5-7, 9), `docs/bolumler/S-gorsel-RAPOR.md`, `docs/pixelbolt/bina-cevre.md`, `docs/KARARLAR.md` (39-43), `data/buildings/` (bina kimlikleri, seviyeleri).

## Yapılacaklar
1. **Binalar** `buildings/<id>`: `wall`, `watchtower`, `storage`, `farm`, `engineering_workshop`, `ammo_workshop`, `hospital`, `research_desk` (boyutlar S raporu ve Art Bible 7; genişlik 16'nın katı). Animasyonlar: `construction` (4 kare: iskele, %33, %66, bitmiş), `idle` (seviye 1; jeneratör/çiftlik gibi uygunsa döngülü birkaç kare), seviyesi olan binalarda `idle_2`, `idle_3` (görünür yükseltme: güçlendirme, ek kat, metal kaplama), `damaged`, `destroyed` (6 kare @12, döngüsüz). Bütün animasyonlarda kare boyutu aynı. Yamalı ahşap, taş, hurda metal; yeşil yok; pencerelerde lamba sarısı.
2. **Nesneler** `environment/<id>` (tek kare `idle`): 6 toplanabilir (`wood/metal/food/ammo/medicine/fuel_pickup`, 16x16, 1 px kontur, uygunsa 2 kare süzülme), `supply_cache` (`idle` kapalı + `open`), engeller `debris`, `barricade`, `broken_bridge`, `checkpoint_gate`, `locked_door` (mevcut yer tutucu boyutlarına bak: `scenes/` içindeki ilgili sahneler), `vehicle_wreck`, `vehicle`, `vehicle_sign`, `document`, `story_point`. Pixelbolt `scene`, `autotile` ve `bodies` araçlarından uygun olanları kullan.
3. **Zemin karoları (isteğe bağlı, sona bırak):** Art Bible 7'deki `ground_top_a/b/c`, `ground_fill`, `ground_edge_l/r` (16x16, Pixelbolt `ground` autotile ön ayarından başlanabilir) `assets/environment/ground/` altına. Oyuna bağlamak senin işin değil; raporda belirt.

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

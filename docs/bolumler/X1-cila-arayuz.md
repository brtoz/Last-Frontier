# X1. Cila: Arayüz, İkonlar ve Portreler

**Dal:** `bolum/cila-arayuz` · **GDD:** 13 (arayüz), 15

Önce oku: `docs/MIMARI.md` (Sahiplik, Ayarlar), `docs/ART-BIBLE.md` (arayüz, renkler), `docs/KARARLAR.md` (43-46), `docs/HIKAYE.md` (karakter görünüşleri), raporlar `E/K/R-arayuz*-RAPOR.md`, `W-menu-RAPOR.md`, `V1-RAPOR.md`, `V3-varlik-arkaplan-RAPOR.md` (UI ikonları). Mevcut stil `scripts/ui/ui_style.gd`.

X2 (oyun cilası) aynı anda çalışıyor; onun klasörlerine (`scripts/visual/`, `scripts/story/`, `data/`, `scripts/ai/`, `scripts/buildings/`, `assets/buildings|effects|environment`) dokunma.

## Yapılacaklar
1. **Kaynak ikonları HUD'a:** `assets/ui/icon_*.png` (V3, 16x16: wood, metal, food, ammo, medicine, fuel, health, day, night, build, upgrade). HUD kaynak satırı, gündüz/gece göstergesi, can; yönetim menüsü, inşa/geliştirme maliyetleri, görev ödülleri ve araştırma maliyetlerinde metin yerine/yanında ikon. Ölçek tam sayı (16 px veya 2x).
2. **Eksik ikonlar (Pixelbolt ile üret):** rol ikonları (`icon_role_worker|soldier|doctor|engineer`) ve bina ikonları (`icon_bld_<bina_id>`, 9 bina) 16x16; nerede kullanılacakları: yönetim menüsü rol listesi, inşa menüsü. Kaynağı `art/pixelbolt/ui/`, betik `tools/art/build_ui.sh`, kayıt `docs/pixelbolt/URETIM-KAYDI.md` (yeni "X1" bölümü).
3. **Portreler (Pixelbolt):** diyalogda konuşan karakterler: Lider (oyuncu), Ece, Kemal, Leyla, Selim, Erdem; ayrıca telsiz/bilinmeyen için genel bir portre. 48x48 (HIKAYE ve V1 karakter görünüşleriyle tutarlı; oyuncu turuncu atkı). `assets/ui/portraits/<id>.png`. `DialogueBox` yer tutucu portre yerine konuşan adına göre portreyi göstersin (eşleme tablosu, bilinmeyen ad → genel portre). Konuşan adları için `data/dialogues/*.tres` içindeki `speaker` değerlerine bak (yalnız oku). X2 "Leyla'nın notları" konuşanını ekleyecek (`speaker: "Leyla'nın Notları"`): bunun için not/defter görünümlü bir portre üret.
4. **Ana menü çizimi:** yer tutucu arka plan yerine Pixelbolt ile üretilmiş bir menü sahnesi (ör. alacakaranlıkta duvarlı yerleşim, kamp ateşi; V3'ün `baslangic` parallax katmanlarını kullanmak serbest) ve oyun adı başlığı (piksel yazı). 640x360. Ayarlar ve duraklatma ekranlarına uygun çerçeve/panel stili.
5. **HUD düzeni:** 640x360'ta ikonlarla sığan, sade bir yerleşim; güvenli alan (W'nin hesabı) ve 19.5:9 / 4:3'te taşma yok. Düğmeler en az 32 px. Gece okunabilirliği.
6. **İpucu bayrağı Settings'e (KARARLAR 44, W önerisi):** `HintStore`'un "görüldü" bilgisi `Settings` (`user://settings.cfg`) üzerinden saklansın; Settings'e küçük bir API ekleyebilirsin (`get_value/set_value` ya da `hints_seen`), bu bir koordinatör dosyası istisnasıdır, raporda yaz. Eski ipucu dosyası varsa bir kez taşınır.
7. `tests/test_cila_arayuz.gd`: ikon dosyaları yükleniyor ve 16x16, alfa 0/255; HUD'da ikonlar var; portre eşlemesi (bilinen ad, bilinmeyen ad, Leyla'nın Notları); portre dosyaları 48x48; menü arka planı yükleniyor; ipucu bayrağının Settings'te saklanması ve sıfırlanması; 4 en-boy oranında HUD taşmaması.

## Sahiplik
`scripts/ui/`, `scenes/ui/` (menu dahil), `assets/ui/`, `art/pixelbolt/ui/`, `art/onizleme/ui/`, `tools/art/build_ui.sh`; istisna: `scripts/core/settings.gd` içinde ipucu API'si.

## Kurallar
- Görseller yalnızca Pixelbolt (`npx -y pixelbolt@0.26.0 ...`; KARARLAR 43, 44). Serbest renkler, alfa 0/255, anti-aliasing yok. Önizlemeler `art/onizleme/ui/` (8x). İlk portre önizlemesi hazır olunca koordinatöre `send_message` ile haber ver ve beklemeden devam et.
- Ekran görüntüsü: `xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720` ile ana menü, HUD (gündüz/gece), bir diyalog (portreli), yönetim menüsü. Raporda anlat.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ; rapor `docs/bolumler/X1-RAPOR.md` (değişen ekranlar, üretilen görseller, yeniden üretim komutu, "onay bekleyen kararlar"); dal gönderildi. Cihazda denenmedi diye belirt.

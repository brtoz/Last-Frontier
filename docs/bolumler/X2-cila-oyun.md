# X2. Cila: Efektler, Işıklar ve Hikâye Eksikleri

**Dal:** `bolum/cila-oyun` · **GDD:** 13.2, 13.4, 4, hikâye bölümleri

Önce oku: `docs/MIMARI.md` (Sahiplik, Görsel sözleşmesi, Ayarlar/PerfQuality), `docs/ART-BIBLE.md`, `docs/KARARLAR.md` (43-46), `docs/HIKAYE.md`, raporlar `S-gorsel-RAPOR.md`, `T-performans-RAPOR.md`, `V2-RAPOR.md`, `V3-varlik-arkaplan-RAPOR.md`, `Q-hikaye-RAPOR.md` ("Bilinen eksikler", "Diğer bölümlere istekler"), `O-zombi2-RAPOR.md`.

X1 (arayüz cilası) aynı anda çalışıyor; `scripts/ui/`, `scenes/ui/`, `assets/ui/` X1'in.

## Yapılacaklar
1. **Efekt kareleri:** V3'ün `assets/effects/<id>/` kareleri (blood_human, blood_zombie, dust, hit_spark, muzzle_flash, explosion, build_sparkle, spit vb.) S'nin `Fx` efektlerine bağlansın: sprite efekti (tek seferlik `AnimatedSprite2D`, havuzdan: `NodePool`) + kaliteye göre parçacık (DÜŞÜK'te yalnız sprite ya da en az parçacık, `PerfQuality`). Kare dosyası yoksa eski parçacık yolu kalır.
2. **Kamp ateşi ve lambalar:** `campfire` ve `lamp_flame` kareleri `Visuals/Lights` noktalarında; ışık titremesi kareyle uyumlu.
3. **Pencere ışıkları (gece parlaması):** V2'nin araç zinciriyle (`tools/art/build_bina.sh`, Pixelbolt) binalar için `<id>_light.png` / ışık karesi katmanı üret; gece ve akşamda CanvasModulate'ten etkilenmeyen (unshaded/ayrı ışık katmanı) bir katman olarak bina görünümüne eklensin; seviye ve hasar durumuna göre değişsin (yıkıkta sönük). Kalite DÜŞÜK'te de görünür olabilir (ucuz), raporda belirt.
4. **Zemin karoları:** `assets/environment/ground/ground_*.png` (V2) üs haritasında ve bölge sahnelerinde mevcut zemin çiziminin yerine; tekrar dikişsiz, kalite etkisi yok.
5. **Leyla'nın notları (KARARLAR 45):** Leyla öldüyse (`leyla_oldu`), sonraki diyaloglarda Leyla'nın replikleri "Leyla'nın Notları" konuşanıyla, oyuncunun onun bıraktığı notlardan okuduğu biçimde gelir (metinler not diline uyarlanmış ayrı satırlar; örn. "Notta: ..."). İlk seferde Ece Leyla'nın ölümüne kısa bir cümleyle değinir. Uygulama: StoryDirector/diyalog isteğinde koşullu alternatif satırlar (`data/dialogues/` içinde `alt_if_dead` benzeri alan veya ayrı `_notlar` diyaloglar). Kurtarılmadıysa (hiç katılmadı) hikâye zaten onu konuşturmuyor mu, kontrol et; aynı yol kullanılsın.
6. **Resmî ek saldırı API'si (Q isteği):** `WaveManager.add_extra(kinds: Dictionary, side: int, delay_frac: float)`; ek zombiler `wave_started` sayısına girer. `StoryDirector._add_force_attack` bunu kullansın. Mevcut testler aynı sonucu vermeli.
7. **Bölüm kilitleri (HIKAYE):** Çiftlik inşa noktası Bölüm 2 bitene kadar (`bolum2_tamam`), Araştırma Masası Bölüm 3 bitene kadar (`bolum3_tamam`) kilitli; inşa isteminde "kilitli: <neden>" gösterilsin (istem metni için mevcut inşa istemi yolunu kullan; arayüz dosyasına dokunman gerekirse en küçük ekleme ve raporda yaz). Yüklemede doğru durum.
8. **Kayıt sırası (Q isteği):** `SaveManager.LOAD_ORDER` içine `"story_director"`, `"player"`'dan sonra ve `"quests"`'ten önce (koordinatör dosyası istisnası, raporda yaz).
9. `tests/test_cila_oyun.gd`: efekt sprite'ı yükleniyor ve bitince havuza dönüyor, kare dosyası yokken parçacık yolu; kamp ateşi/lamba kareleri; pencere ışık katmanı gece görünür, yıkıkta kapalı; zemin karoları yükleniyor; Leyla öldüyse alternatif satırlar ve ilk değinme bir kez; `add_extra` sayıya giriyor ve force saldırısı aynı; kilitler bayrakla açılıyor ve yüklemede korunuyor; LOAD_ORDER.

## Sahiplik
`scripts/visual/`, `scenes/effects/`, `shaders/`, `scripts/story/`, `data/story/`, `data/dialogues/`, `scenes/systems/wave_manager*` ve `scripts/ai/zombies/` (yalnız `add_extra`), `scripts/buildings/` ve `data/buildings/` (yalnız kilit), `assets/buildings/` (ışık katmanları), `art/pixelbolt/buildings/`, `tools/art/build_bina.sh`, `test_map`/bölge sahnelerinde zemin; istisna: `scripts/save/save_manager.gd` LOAD_ORDER.

## Kurallar
- Görseller yalnızca Pixelbolt (`npx -y pixelbolt@0.26.0 ...`; KARARLAR 43, 44). Serbest renkler, alfa 0/255.
- Hikâye testlerini ve oyun içi denemeyi bozma. Bot denemesi istersen: oyun sahnesi `res://scenes/world/test_map.tscn` doğrudan açılır.
- Ekran görüntüsü (xvfb, 1280x720): üs gece (pencere ışıkları, kamp ateşi, lambalar), gece savaşı (kan, kıvılcım, namlu), zemin. Raporda anlat.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ; rapor `docs/bolumler/X2-RAPOR.md` ("onay bekleyen kararlar" dahil); dal gönderildi. Cihazda denenmedi diye belirt.

# B2. Ara Sahneler ve Ses Kayıtları

**Dal:** `bolum/ara-sahne` · **GDD:** 11.4, 14.3

Önce oku:
- `docs/bolumler/PLAN-ASAMA9.md` (B2).
- `docs/HIKAYE.md`.
- `docs/ART-BIBLE.md`.
- `docs/MIMARI.md`: Hikâye sözleşmesi, Sahiplik, Yerelleştirme.
- `docs/KARARLAR.md` (24, 35, 43, 45, 62).
- Raporlar: `Q-hikaye-RAPOR.md`, `X2-RAPOR.md`, `U-ses-RAPOR.md`, `Y2-RAPOR.md`.

Aynı anda çalışan oturumlar:
- B1 (arayüz): `scripts/ui/`.
- B3 (performans, denge).

## Yapılacaklar
1. **Ara sahne sistemi:**
   - Veri: `data/story/cutscenes/<id>.tres`. Her pano için görsel, Türkçe metin ve süre/kaydırma bilgisi.
   - Oynatıcı: `scenes/story/cutscene_player.tscn`.
     - Panolar yavaş kaydırmayla (Ken Burns) gösterilir. Metin alt bantta yazılır.
     - Dokununca bir sonraki panoya geçilir. "Geç" düğmesi ve müzik vardır.
     - Oyun duraklar; sinyaller `cutscene_started` / `cutscene_finished`.
   - Her sahne bir kez gösterilir. Hangilerinin görüldüğü `Settings` ya da kayıtta tutulur. Ayarlardan ya da ana menüden tekrar izlenebilir; düğmeyi B1 değil sen ekle, `scripts/ui/menu/` içinde en küçük ekleme.
2. **Beş ara sahne**, her biri 3–5 pano (KARARLAR 62):
   - Açılış: yeni oyun.
   - İlk büyük saldırı: Bölüm 3, beşinci gece sonrası.
   - Yer altı tesisi: Bölüm 8, laboratuvar.
   - İki final: Yeni Şafak ve Kapalı Kapılar. Sonsöz ekranından önce oynar.
   - Tetikler StoryDirector bayraklarına bağlanır.
   - Metinler HIKAYE tonunda, kısa ve gerilimli olur.
   - Panolar Pixelbolt ile çizilir (`npx -y pixelbolt@0.26.0`, KARARLAR 43). Kaynak `art/pixelbolt/cutscenes/`, çıktı `assets/story/cutscenes/`. Boyut 640x360 ya da kaydırma payı için biraz büyük olur. Önizlemeler `art/onizleme/cutscenes/`.
3. **Ses kayıtları:** 8–10 adet (teyp ve telsiz).
   - Veri: `data/story/recordings/<id>.tres`.
     - Konuşan karakter.
     - Türkçe metin (altyazı, `tr()` ile).
     - Ses dosya yolları `assets/story/recordings/<id>_tr.ogg` ve `<id>_en.ogg`.
     - Ses tarifi: yaş, ton, ortam (ör. "orta yaşlı kadın, yorgun, telsiz cızırtısı").
   - Kayıtlar haritada (teyp nesnesi) ya da mevcut telsiz/belge anlarında bulunur. Yerleştirme HIKAYE ile uyumlu olmalı. Bölge sahnelerinde yalnızca `StoryMarkers` altına eklenir.
   - Oynatma: altyazıyla çalınır; ses dosyası yoksa yalnız altyazı gösterilir, okuma süresi kadar.
   - Belge arşivinde dinlenebilir. Belge listesi arayüzüne en küçük eklemeyi yap ve raporla.
   - Bulunanlar kayda girer.
   - **Seslendirmeyi sen yapma.** Koordinatör ElevenLabs ile Türkçe ve İngilizce üretecek. Senin işin:
     - Metinleri yazmak.
     - Her konuşan için ses tarifini yazmak.
     - Dosya adlarını sabitlemek.
     - Oynatıcıyı ses dosyası yokken de çalışır bırakmak.
     - `docs/bolumler/B2-SESLER.md` hazırlamak: her kayıt için kimlik, konuşan, ses tarifi, TR metin, EN metin, hedef süre.
4. **Çeviri:** ara sahne ve kayıt metinlerinin İngilizcesi `locale/en_content.po`'ya girer. Dosya sonunda `# --- B2 ---` başlığı kullanılır, SOZLUK'a uyulur.
5. `tests/test_ara_sahne.gd`:
   - Beş sahne yükleniyor, panoları ve görselleri var.
   - Tetikler doğru bayrakta çalışıyor, bir kez gösteriliyor.
   - "Geç" çalışıyor.
   - Kayıtlar yükleniyor ve sessiz modda altyazıyla oynuyor.
   - Bulunan kayıtlar kayda giriyor.
   - Final sahnesi sonsözden önce.
   - Hikâye testleri bozulmuyor.

## Sahiplik
`scripts/story/cutscene*`, `scripts/story/recording*`, `scenes/story/`, `data/story/cutscenes/`, `data/story/recordings/`, `art/pixelbolt/cutscenes/`, `assets/story/`, `locale/en_content.po` (yalnız B2 bölümü).

İstisnalar:
- StoryDirector tetikleri.
- Bölgelerde `StoryMarkers`.
- `scripts/ui/menu/` tekrar izleme.
- Belge arşivinde dinleme.
- Sonsöz ekranında final sahnesi bekleme. Bunlar en küçük eklemelerle yapılır ve raporlanır.

## Kurallar
- Ekran görüntüsü: her ara sahneden bir pano ve bir kayıt oynarken altyazı.
- `override.cfg` ile `test.sh` asla birlikte çalıştırılmaz.

## Bitti ölçütü
- `tools/check.sh` ve `tools/test.sh` TEMİZ.
- `B2-RAPOR.md` ve `B2-SESLER.md` yazıldı.
- Dal gönderildi.
- Raporda cihazda denenmediği belirtildi.

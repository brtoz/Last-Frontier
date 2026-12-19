# Aşama 8, Dalga A entegrasyonu (Y1, Y2 + yayın paketi)

Dal: `entegrasyon/asama8-a` (main + `bolum/dil-arayuz` + `bolum/dil-icerik`). Çakışma yok.

## Koordinatör düzeltmeleri
- Sahnelere gömülü 29 görünen ad (depolar, engeller, hikâye noktaları: "Yıkık köprü", "Silah deposu"...) iki çıkarıcının arasında kalmıştı: `en_content.po`'ya çevirileri eklendi, Y2'nin `content_extract.gd`'si artık `scenes/world` sahnelerini de tarıyor (Y1'in `--content` listesiyle aynı; tek fark kodda tanımlı `notes_intro`, `en_ui.po`'da).
- `test_dil_arayuz.gd` → `STRICT_CONTENT = true`: İngilizcede ekranda Türkçe veri metni kalırsa test hata verir.
- `store/.gdignore`: mağaza görselleri oyuna/APK'ya girmesin.

## Denetim
- `tools/check.sh` TEMİZ, `tools/test.sh` TOPLAM TEMİZ (yeni: `test_dil_temel`, `test_dil_arayuz`, `test_dil_icerik`).
- İçerik: 373 anahtar, eksik yok. Arayüz: 225 anahtar.
- Bot: zorla + teslim, 8. günde "Kapalı Kapılar", betik hatası yok.
- İngilizce ekran görüntüleri (Y1 aracıyla, birleşik dalda): menü, ayarlar (dil), HUD, yönetim (birlikler/binalar/araştırma/görevler), diyalog, duraklatma. Mağaza için 6'sı `store/ekran/en/`.

## Yayın paketi (main'de)
- `tools/export_android.sh apk|aab|aab-release`; Gradle (AGP 8.10.1, Gradle 8.11.1, JDK 17), hedef SDK 36, min SDK 24. Yayın AAB'si yükleme anahtarıyla imzalı, izin yok.
- `store/`: mağaza metinleri TR/EN, simge 512, tanıtım 1024x500, ekran görüntüleri, gizlilik politikası, derecelendirme/veri güvenliği. `docs/YAYIN.md`: Play Console rehberi (yeni kişisel hesaplarda 12 test kullanıcısı / 14 gün kapalı test şartı).
- Yükleme anahtarı kullanıcıya teslim edildi, depoda yok.

## Bilinen
- Y1'in bulduğu yükleme döngüsü (BuildingData ↔ ResearchManager ↔ research_tree.tres): oyunda sorun yok, ama dışa aktarmada bir kez dönüştürme hatası verebiliyor (Aşama 7'de görüldü, sonraki derlemelerde yok). Dalga B'de çözülmesi önerilir.
- Cinsiyet zamirleri: Leyla "she"; diğer karakterler tarafsız (HIKAYE'de belirtilmemiş).

## Onay bekleyen kararlar
Y1 8 (terimler: Base, Lv., Ammo, Cache, Use, Keep Playing...), Y2 8 (shelter / Last Refuge, Depot, Farm, Master Kemal, New Dawn / Closed Gates, bölge adları, zamirler, %20 aşımı).

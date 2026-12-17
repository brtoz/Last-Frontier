# G. Art Bible

**Dal:** `bolum/sanat` · **GDD:** 13, 20.4, 17.5-17.6

## Yapılacaklar
1. `docs/ART-BIBLE.md`: GDD 13.5'teki her standardı somut değerlerle belirle:
   - Pixel ölçeği ve oyun çözünürlüğü (proje 640x360 sanal çözünürlük, tam sayı ölçekleme, filtre kapalı kullanıyor).
   - Karakter yükseklikleri: oyuncu, birlikler, Walker, Runner (ileride Brute, Spitter) piksel cinsinden. Kod şu an oyuncu için yaklaşık 16x32 yer tutucu varsayıyor; farklı bir değer önerirsen gerekçesini yaz.
   - Renk paleti: sınırlı bir ana palet (hex kodlarıyla), gündüz ve gece için ayrı ton önerileri, zombi/insan/bina ayrımı için renk kuralları.
   - Kontur kullanımı, ışık yönü, gölgelendirme kuralları.
   - Animasyon kare sayıları ve FPS: GDD 13.3'teki her animasyon için (oyuncu, zombiler, birlikler).
   - Sprite sheet düzeni: kare boyutu, satır/sütun düzeni, pivot/ayak noktası (zemin y = 0'a basar), dosya adlandırma (`assets/<kategori>/<ad>_<animasyon>.png` gibi).
   - Zemin, bina ve çevre ölçekleri; parallax katman sayısı ve hızları.
   - Mobil performans sınırları (GDD 17.6): en büyük doku boyutu, atlas kullanımı.
   - Geçici (yer tutucu) ve final varlıkların ayrımı (GDD 20.4).
2. Görsel referanslar (Until We Die, Kingdom Two Crowns) yalnızca ruh ve yaklaşım olarak anlatılır; bu oyunların varlıkları kopyalanmaz, birebir taklit edilmez (GDD 13.1).
3. `docs/pixelbolt/`: Pixelbolt için üretim tarifleri (GDD 20.4): her varlık türü için şablon istem metni ve ayarlar (boyut, palet, arka plan şeffaf, kare sayısı). Pixelbolt'un tam ayar adlarını bilmiyorsan genel yaz ve bunu belirt.
4. `assets/palette/`: paleti Godot'ta kullanılabilecek bir biçimde de ver (ör. `palette.gpl` veya küçük bir `palette.png` + hex listesi).

## Kapsam dışı
Gerçek sprite üretimi, kod değişikliği.

## Sahiplik
Yalnızca `docs/ART-BIBLE.md`, `docs/pixelbolt/`, `assets/palette/`, `docs/bolumler/G-sanat-RAPOR.md`.

## Bitti ölçütü
Belge tamam, rapor yazıldı, dal gönderildi. Kod değişmediği için `tools/check.sh` yalnızca bozulmadığını görmek için çalıştırılır.

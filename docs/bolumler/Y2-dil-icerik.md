# Y2. Dil: İçerik Çevirisi

**Dal:** `bolum/dil-icerik` · **KARARLAR:** 45, 49, 52

Önce oku: `docs/MIMARI.md` (**Yerelleştirme sözleşmesi**), `docs/HIKAYE.md` (ton, karakterler), `docs/KARARLAR.md`, raporlar `Q-hikaye-RAPOR.md`, `X2-RAPOR.md` (Leyla'nın Notları), `M-gorev-RAPOR.md`, `N-teknoloji-RAPOR.md`.

Y1 aynı anda arayüzü çeviriyor ve veri metinlerini ekrana basan kodu `tr()` ile sarıyor. Sen yalnız `locale/en_content.po` yazarsın; `data/` dosyalarını değiştirme (metin hatası bulursan raporda listele).

## Yapılacaklar
1. **Çıkarma:** `data/` altındaki görünen bütün metinler.
   - Diyalog satırları (`speaker`, `text`) ve 10 "Leyla'nın Notları" diyaloğu.
   - Belgeler, görevler (başlık, açıklama, hedef metinleri), araştırmalar (`title`, `description`).
   - Binalar ve bölgeler (`display_name`), birlik rolleri, kaynak adları (veride ise).
   - Sonsöz paragrafları ve final başlıkları, telsiz yayınları, keşif karşılaşmaları.
   - Geçici betik `tools/i18n/content_extract.gd`. Y1'in `tools/i18n/extract.gd --content` betiği gelince ona uyumlan; aynı anahtar listesini vermeli.
2. **Çeviri** (`locale/en_content.po`), anahtar Türkçe kaynak metin:
   - Ton kısa, sade ve gerilimli (HIKAYE). Diyaloglar konuşma dilinde, belgeler kayıt/rapor diliyle.
   - Özel adlar değişmez: "Son Sınır" (yayın ve oyun adı), Ece, Kemal, Leyla, Selim, Erdem, Denek 0, SINIR-7.
   - Bölge ve bina adları çevrilir (Hospital, Industrial Zone...). "Leyla'nın Notları" → "Leyla's Notes".
   - Tutarlı bir sözlük: aynı terim her yerde aynı (`locale/SOZLUK.md`: TR → EN).
3. **Biçim:** satırdaki `%s`/`%d` yer tutucuları ve `\n\n` paragraf ayırıcıları korunur. Diyalog kutusuna sığması için İngilizce satır Türkçeden belirgin uzun olmasın (yaklaşık %20 sınırı; aşanları raporla).
4. `tests/test_dil_icerik.gd`:
   - `data/` içindeki her görünen metnin `en_content.po`'da boş olmayan bir karşılığı var.
   - Yer tutucular eşleşiyor.
   - Özel adlar korunmuş.
   - `.po` geçerli ve Godot'ta yükleniyor (`load()` → `Translation`, örnek anahtarlar çevriliyor).
   - Sözlükteki terimler tutarlı.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/Y2-RAPOR.md` (metin sayıları, sözlük, belirgin çeviri tercihleri ve "onay bekleyen kararlar"), dal gönderildi.

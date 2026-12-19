# Y2. Dil: İçerik Çevirisi: Rapor

**Dal:** `bolum/dil-icerik` · **Durum:** bitti, `tools/check.sh` ve `tools/test.sh` TEMİZ. Cihazda denenmedi.

## Ne yapıldı
| Dosya | İçerik |
|---|---|
| `locale/en_content.po` | `data/` içindeki bütün görünen metinlerin İngilizcesi: **345 benzersiz anahtar**, ~2960 Türkçe kelime. Anahtar Türkçe kaynak metnin kendisi (MIMARI). |
| `locale/SOZLUK.md` | TR → EN sözlüğü: çevrilmeyen özel adlar, unvanlar, yerler, binalar, oyun terimleri, final adları, biçim kuralları. Y1 de bunu kullanmalı. |
| `tools/i18n/content_extract.gd` + `.tscn` | Geçici içerik çıkarma betiği (aşağıda). |
| `tests/test_dil_icerik.gd` | Kapsam, yer tutucu, özel ad, sözlük ve `.po` yükleme testleri. |

`data/` dosyalarına dokunulmadı.

### Metin sayıları (benzersiz anahtar; aynı metin bir kez sayılır)
| Tür | Anahtar | Kelime (TR) |
|---|---|---|
| Diyalog satırları, konuşan adları, seçenekler (telsiz yayınları dahil, 55 dosya) | 110 | 1041 |
| Leyla'nın Notları (10 diyalog, `data/dialogues/notlar/`) | 16 | 206 |
| Görevler (başlık, açıklama, hedef metinleri; 25 görev) | 106 | 509 |
| Belgeler (başlık + metin; 17 belge) | 34 | 610 |
| Araştırmalar (başlık + açıklama; 16) | 32 | 228 |
| Sonsöz paragrafları ve final başlıkları (+ StoryDirector `notes_intro`) | 21 | 294 |
| Bölgeler (`display_name`, `unlock_hint`) | 14 | 54 |
| Binalar (`display_name`) | 8 | 15 |
| Zombi adları (`display_name`; zaten İngilizce/özel ad) | 4 | 4 |

Birlik rolleri, kaynak adları ve araştırma dalı adları `data/` içinde değil, kodda (`Const`, `ResearchTree.BRANCHES`): Y1'in `en_ui.po` kapsamında. Sözlükte karşılıkları var (soldier/worker/engineer, food/medicine/metal/fuel/ammo/wood).

### Çıkarma betiği
```
godot --headless --path . res://tools/i18n/content_extract.tscn -- [--out=dosya.pot] [--check=locale/en_content.po]
```
- `data/` altındaki her `.tres`'i yükler, betik değişkenlerini gezer. Görünen alanlar: `title`, `description`, `text`, `display_name`, `unlock_hint`; diyalog `lines[].speaker` / `lines[].text`; `choices`; `EpilogueData`'nın bütün String alanları (başlıklar `title_yeni_safak` / `title_kapali_kapilar` betik varsayılanından gelir). Alt kaynaklar (görev hedefleri) gezilir; başka bir veri dosyasına bağlantı (görevin diyaloğu) kendi dosyasında sayılır.
- Veride olmayan ama diyalog kutusunda gösterilen iki kod metni de alınır: `StoryDirector.NOTES_SPEAKER` ("Leyla'nın Notları") ve `notes_intro` (Ece'nin ilk değinmesi).
- `--check`: eksik / boş / fazla anahtar listesi; eksik veya boş varsa çıkış kodu 1.
- `--script` kipinde değil **sahne olarak** çalışır: `--script` kipinde autoload'lar ve sınıf adları hazır olmadığından veri betikleri derlenmiyor.
- Döngüsel bağımlılık nedeniyle (`building_data.gd` → `research_manager.gd` → `research_tree.tres` → `hospital.tres` → `building_data.gd`) önce `research_manager.gd` yüklenir; yoksa bina verisi tek başına yüklenemiyor (oyunda sorun yok, yalnız soğuk yüklemede).
- Testler `collect()` ve `parse_po()` işlevlerini doğrudan kullanır.

## Nasıl test edildi
`tests/test_dil_icerik.gd`:
- `en_content.po` `load()` ile `Translation` oluyor, dili `en`.
- `collect()`'in verdiği her metnin Godot'un okuduğu `.po`'da boş olmayan çevirisi var (345/345); `.po`'da veride olmayan anahtar yok.
- Godot'un `.po` okuyucusu ile betiğin okuyucusu aynı sayıda anahtar görüyor (kaçışlar doğru).
- Yer tutucular (`%d`, `%s`...) aynı ve aynı sırada; satır sonu (`\n`) sayısı aynı.
- Özel adlar (Son Sınır, SON SINIR, SINIR-7, Denek 0, Ece, Kemal, Leyla, Selim, Erdem, Atlas, zombi türleri) Türkçede varsa İngilizcede aynen var; "Last Frontier", "Subject 0", "BORDER-7" gibi çevrilmiş hâller yok.
- Sözlük: 36 terim (SOZLUK.md'de ✔ işaretli). Türkçe metin terimi içeriyorsa İngilizce karşılığı içermeli. İlk çalıştırmada 3 tutarsızlık yakaladı, düzeltildi.
- `TranslationServer` üzerinden `tr()` çalışıyor (en: "Last Refuge", "New Dawn"; tr: kaynak metin), sonsöz kalıbı `tr(metin) % 3` doğru biçimleniyor.

`tools/check.sh` TEMİZ, `tools/test.sh` TOPLAM TEMİZ (bütün testler).

## Belirgin çeviri tercihleri
- **Ton:** diyaloglar kısa, konuşma dili (it's, we'll, "Hold till dawn"); belgeler kayıt dili, büyük harfli başlıklar (CLASSIFIED, TOP SECRET, LOG, D+3).
- **sığınak:** oyuncunun kampı "shelter" ("İlk Sığınak" → "First Shelter"), Son Sığınak ve yayındaki sığınak "refuge" ("Last Refuge"). Türkçede aynı kelime; İngilizcede ayırmak yayının kimden geldiğini daha açık kılıyor.
- **tedavi:** aranan çare "cure", SINIR-7'nin kendisi "treatment" (yaraları kapatan tedavi). "Gelişmiş Tedavi" araştırması "Advanced Treatment".
- **Depo** binası "Depot" ("Storehouse" yerine: kısa ve görev hedeflerinde %20 sınırını koruyor). Fabrika deposu "factory warehouse".
- **Gıda Üretim Alanı** → "Farm" (birebir çeviri çok uzun; bina kimliği de `farm`).
- **Usta Kemal** → "Master Kemal"; "Usta, affet." → "Forgive me, Master." "Usta işi iskele" → "Master-grade scaffolds".
- **Lider** → "Leader" (özel ad değil, hitap).
- **hışırtı** → "static"; "Notta:" → "Note:", "Altı çizilmiş:" → "Underlined:".
- **Final adları:** "New Dawn" / "Closed Gates".
- Yüzdeler İngilizce sırayla: "%30 hızlı" → "30% faster", "Asker hasarı %20 artar" → "Soldier damage +20%" (araştırma açıklamaları kısa, etki diliyle).
- "Kasaba", "Orman", "Sanayi" gibi bölge adları cümle içinde de çevrildi: "the Town", "the Forest", "the Industrial Zone" (kısa yerlerde "Industrial").
- Zamirler: Türkçe metin cinsiyet belirtmiyor. Leyla için "she/her" (belge ve sonsözlerde kaçınılmaz), eczacı için "her" (telsizde "Bir kadın sesi" olarak duyuluyor). Selim, Erdem, Kemal ve güvenlik şefi için mümkün olan her yerde ad veya tarafsız yapı kullanıldı.

### Uzunluk (%20 sınırı)
Toplamda İngilizce, Türkçenin %106'sı (karakter). Diyalog satırları, belgeler, sonsözler ve uzun açıklamaların hepsi ≤%120. Sınırı aşanlar yalnız kısa başlık/hedef metinleri (Türkçesi ≤34 karakter, en fazla +9 karakter); bunlar diyalog kutusuna değil görev/araştırma listelerine çıkıyor:
`Depo`→`Depot`, `Son Gece`→`The Last Night`, `Yayın odasına gir`→`Enter the broadcast room`, `İlk geceyi geç`→`Survive night one`, `Depo kur`→`Build a depot`, `Karantina emrini bul`, `Muhtarın notunu bul`, `Köprüyü onar`, `Hastane yolundaki kapıyı aç`, `Yerleşime dön`, `Büyük Topluluk`, `Sanayi barikatını aç`→`Open the Industrial barricade`, `Yer Altı Tesisi`, `Güvenlik kapısını kartla aç`, `Yerleşime kaç`, `Gerçek`→`The Truth`, `Tesis tahliye emri`, `Muhtarın notu`, `Kayıp Atlas Çalışanı`, `İri Olan`, `Eczacıyı kurtar`, `Hattın Son Askerleri`, `Orman'a git`, `Kayıpsız Gece`, `Hurda aracı onart`, `Kış Hazırlığı`, `İlaç Üretimi araştırmasını tamamla`, `Fabrika Deposu`, `Yıkık köprüyü onar`, `Yoldaki enkazı temizle`, araştırma adları (`Asker Eğitimi`, `Çelik Takviye`, `İlaç Üretimi`, `İnşaat Teknikleri`, `Seri Üretim`, `Verimli Üretim`).
Taşma Y1'in ekran denetiminde çıkarsa bu listeden kısaltılabilir.

## Veride bulunan küçük metin sorunları (data/ değiştirilmedi)
- `data/quests/yan_kemal_arac.tres` açıklama: "Usta Kemal **Askerî** bölgedeki..." cümle ortasında büyük harf; "askerî bölgedeki" olmalı.
- `data/regions/sanayi.tres` `unlock_hint`: "Askerî kayıtlarını bul" iyelik eki sahipsiz kalıyor; "Askerî kayıtları bul" daha doğru.

## Bilinen eksikler
- Cihazda denenmedi; İngilizce metnin ekranda taşmaması Y1'in (taşma denetimi) kapsamında.
- Y1'in `tools/i18n/extract.gd --content` betiği bu dalda yok; uyum Y1 birleşince yapılmalı (aşağıda).
- Sahnelerdeki etkileşim istemleri (`story_point.gd` "- yetersiz" vb.) ve kod içi metinler Y1'de.

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- **Y1:** `en_content.po` yalnız `data/` metinlerini ve iki StoryDirector metnini (`NOTES_SPEAKER`, `notes_intro`) içerir. Bu iki kod metni `tr()` ile çizilirken anahtar zaten burada; `en_ui.po`'ya da eklenirse aynı çeviriyi kullanın ("Leyla's Notes", "Leyla is gone. But her notes are with us; the answers we need are in them."). Bina, bölge ve zombi adları (`display_name`) burada; arayüzde aynı terimleri kullanmak için `locale/SOZLUK.md`.
- **Y1 / koordinatör (uyum isteği):** `extract.gd --content` aynı anahtar listesini vermeli. Kurallar: alanlar `title`, `description`, `text`, `display_name`, `unlock_hint`, diyalog `lines[].speaker/text`, `choices`, `EpilogueData`'nın bütün String alanları (betik varsayılanı başlıklar dahil) ve StoryDirector'ın iki metni; boş metinler atlanır. Gelince `tests/test_dil_icerik.gd` içindeki `EXTRACT.collect()` onunkine çevrilebilir, geçici betik silinebilir. Karşılaştırma: `content_extract.tscn -- --out=a.pot` ile Y1 çıktısının `msgid` kümesi aynı olmalı.
- **Veri yazan herkes:** `data/`'ya yeni görünen metin eklenir ya da değiştirilirse `en_content.po` güncellenmeli; `test_dil_icerik` eksik/fazla anahtarı yakalar.

## Onay bekleyen kararlar
1. **sığınak'ın ikiye ayrılması:** oyuncunun kampı "shelter", Son Sığınak "Last Refuge" / yayında "refuge".
2. **Bina adları:** Depo → "Depot", Gıda Üretim Alanı → "Farm", Savunma Duvarı → "Defense Wall", Araştırma Masası → "Research Desk".
3. **Usta Kemal → "Master Kemal".** Seçenek: "Usta" hiç çevrilmeden "Kemal" ya da "Old Kemal".
4. **Final adları:** "New Dawn" / "Closed Gates".
5. **Bölge adları:** Starting Settlement, Abandoned Town, Forest, Military Checkpoint, Hospital, Industrial Zone, Underground Facility, City Center, Last Refuge.
6. **Zamirler:** Leyla "she", eczacı "her"; diğer karakterlerde tarafsız yapı. Karakterlerin cinsiyeti HIKAYE'de yazılı değil; belirlenirse metin ona göre güncellenir.
7. **Kısa başlık/hedeflerde %20 aşımı** (yukarıdaki liste): görev listesinde sığdığı sürece kabul.
8. **Yüzde biçimi:** araştırma açıklamalarında "+20%" / "20% faster" kısa etki dili.

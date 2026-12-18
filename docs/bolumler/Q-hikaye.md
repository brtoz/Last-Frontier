# Q. Hikâye İçeriği ve Final

**Dal:** `bolum/hikaye` · **GDD:** 11 (tamamı), 12, 15.4

Önce oku: `docs/HIKAYE.md` (onaylı hikâye, tek kaynak), `docs/MIMARI.md` (Hikâye sözleşmesi, Araç, Sahiplik), `docs/KARARLAR.md` (özellikle 21-32), `docs/bolumler/PLAN-ASAMA6.md`, raporlar `M-gorev-RAPOR.md`, `N-teknoloji-RAPOR.md`, `O-zombi2-RAPOR.md`, `P-dunya2-RAPOR.md`, `ENTEGRASYON-ASAMA6-A.md`.

R (Arayüz 3) aynı anda geliştiriliyor: diyalog kutusu, görev ekranı, belge okuyucu, final ekranı onun. Sen yalnızca veri ve hikâye mantığını üret, ona MIMARI sözleşmeleri ve EventBus üzerinden bağlan. Diyalog kutusu yokken diyaloglar oyunu durdurmaz; `dialogue_choice` hedefleri testte sinyalle (`EventBus.dialogue_finished`) simüle edilir.

## Yapılacaklar
1. **Ana görev zinciri (10 bölüm):** `HIKAYE.md` tablosundaki her bölüm için `data/quests/` altında görev(ler). M'nin 12 hedef türünü kullan; bölüm geçişleri `set_chapter` ödülüyle. M'nin yer tutucu Bölüm 1 görevini ve diyaloglarını gerçek metinle değiştir. Her görev başında/sonunda kısa diyalog (`data/dialogues/`), konuşanlar HIKAYE'deki karakterler.
2. **Bayraklar:** görev ödülleriyle `askeri_kayitlari` (Bölüm 5), `anahtar_kart` (Bölüm 7), `yeralti_kayitlari` (Bölüm 8), `erdem_telsizi` (Bölüm 9), `denek0_gecesi` (Bölüm 8, O sonraki gece gönderir), `final_gecesi` (Karar 2 = broadcast). Dr. Leyla kurtarılınca (`survivor_rescued`, `survivor_id == "leyla"`) `leyla_katildi` bayrağını koy. Bölüm 3'ün "büyük sürü" gecesi O'nun Brute şartını (bölüm 3) zaten karşılar; gerekiyorsa görev "5. geceyi geç" ister.
3. **Kararlar:** Karar 1 (Bölüm 7, Selim): `choice_1` = `help` (kaynak + koruma görevi, sonunda kart) | `force` (kart hemen, o gece Sanayi tarafından ek saldırı; O'nun dalga API'si yetmezse raporda iste, yoksa EventBus'a kendi bloğunda istek sinyali ekle). Karar 2 (Bölüm 10): `choice_2` = `broadcast` (final gecesi → `final_gecesi_tamam` gelince "Yeni Şafak") | `surrender` ("Kapalı Kapılar", son savunma yok).
4. **Final ve sonsöz:** `EventBus.story_ending_reached(ending_id, title, epilogue)` yay (`yeni_safak` | `kapali_kapilar`). Sonsöz metni şunlara göre birleşir: kurtarılan kişi sayısı (`GameState.stats`), Karar 1, Kemal ve Leyla'nın sağ olup olmadığı. Final ekranını R çizer.
5. **Belgeler:** `HIKAYE.md`'deki belge izini (Atlas logosu, karantina emri, komutanlık kayıtları, SINIR-7 dosyası, laboratuvar kayıtları, "Kayıp Atlas çalışanının günlüğü" 5 parça) `data/quests/documents/` altında yaz ve P'nin `StoryMarkers/DocSpotN` noktalarına M'nin `document_pickup` sahnesiyle yerleştir (Başlangıç, Kasaba, Orman ve Askerî'deki işaretler dahil).
6. **Telsiz yayınları:** Ece'nin bölüm geçişlerindeki kısa yayınları diyalog olarak (konuşan "Telsiz").
7. **Özel karakterler:** Kemal, Leyla, Selim, Erdem'in görev bağlantıları ve kurtarılan karakterlerin birer yan görevi. HIKAYE'deki yan görev örneklerinden en az 5'i. M'nin "Kış Hazırlığı" görevi başlar başlamaz bitiyor (depoda zaten 40 yiyecek var): hedefi ya da başlangıç şartını düzelt.
8. **StoryDirector** (gerekirse; `scripts/story/`, `scenes/systems/story_director.tscn`, `test_map` → `Systems`): görev verisiyle anlatılamayan mantık (karar sonuçları, sonsöz birleştirme, Leyla bayrağı). Kayıt gerekiyorsa `saveable` (kimlik `story_director`); koordinatöre `LOAD_ORDER` isteği yaz.
9. `tests/test_hikaye.gd`: zincirin bütünlüğü (her bölümün görevi var, ön şartlar ve `set_chapter` 1→10 kesintisiz, kullanılan her diyalog/belge/bayrak var), iki karar dalı, iki final sinyali ve sonsöz değişkenleri, Leyla bayrağı, belgelerin işaretlere yerleştiği, kayıt/yükleme. Testte görevleri hızlıca ilerletmek için sinyalleri doğrudan yayabilirsin.

## Kapsam dışı
Diyalog kutusu, görev ekranı, belge okuyucu, final ekranı (R). Yeni bölge, zombi, araştırma mekaniği (yalnız veri bağlantısı). Görsel ara sahne yok (HIKAYE: yalnızca metin).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/Q-hikaye-RAPOR.md` (bölüm bölüm görev listesi, kararlar, onay bekleyen tasarım seçimleri), dal gönderildi.

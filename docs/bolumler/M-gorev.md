# M. Görev ve Diyalog Sistemi

**Dal:** `bolum/gorev` · **GDD:** 11, 15.4, 7.2 (görev ödülü)

Önce oku: `docs/MIMARI.md` (özellikle Hikâye sözleşmesi), `docs/KARARLAR.md`, `docs/HIKAYE.md`, `docs/bolumler/PLAN-ASAMA6.md`, raporlar `D-birlik-RAPOR.md`, `H-dunya-RAPOR.md`, `I-ekonomi-RAPOR.md`.

N, O ve P aynı anda geliştiriliyor; onlara yalnızca MIMARI sözleşmeleri ve EventBus üzerinden bağlan. Hikâye metinlerini Q (Dalga B) yazacak, ekranları R. Sen sistemi ve birkaç örnek görevi kur.

## Yapılacaklar
1. **Görev verisi:** `QuestData` (Resource, `data/quests/`): `id`, `title`, `description`, `is_main`, `chapter` (ana görevler için), `prerequisite_flags`, `prerequisite_quests`, `auto_start` (şartlar sağlanınca kendiliğinden başlar), sıralı `objectives`, `rewards`: kaynaklar, konulacak bayraklar, `set_chapter`, başlatılacak görevler. Ayrıca `start_dialogue` ve `complete_dialogue` (`DialogueData`), isteğe bağlı `fail_flag`.
2. **Hedef türleri** (her biri EventBus/sistemleri dinler; mevcut sinyaller yetmezse kendi bloğuna sinyal ekle ya da raporda iste):
   - `collect`: depoda X kaynak.
   - `rescue`: N kişi ya da belirli `survivor_id`.
   - `build`: bina id'si.
   - `reach_region`: bölge id'si.
   - `unlock_region`.
   - `find_document`.
   - `survive_nights`: N gece.
   - `flag`: bayrak konunca.
   - `kill`: zombi türü id'si, N adet.
   - `research`: araştırma id'si (N'nin `research_completed` sinyali).
   - `upgrade`: bina id'si + seviye (`building_upgraded`).
   - `dialogue_choice`: diyalog id'si + seçenek; seçim `StoryState.set_choice` ile kaydedilir.
3. **QuestManager** (`scenes/systems/quest_manager.tscn`, `test_map` → `Systems` altına ekle; grup `quest_manager`): MIMARI'deki API; şartlar sağlanınca `auto_start` görevleri başlatır; ana görev bitince ödülleri uygular (bayrak, bölüm, kaynak; kapasite dolarsa fazlası kaybolur, raporda yaz). Görev başlarken ve biterken diyaloğu `dialogue_requested` ile ister.
4. **Belgeler:** `DocumentData` (`id`, `title`, `text`, `region`); toplanabilir belge sahnesi `scenes/world/documents/document_pickup.tscn` (Interactable, "Oku" metni). Toplanınca `document_found` yayılır ve arşive eklenir: `QuestManager.documents()`. Bölgelere yerleştirmeyi P (yeni bölgeler) ve Q (hikâye) yapacak.
5. **Kayıt:** aktif/tamamlanan görevler, hedef ilerlemesi, bulunan belgeler (kimlik `quests`). `SaveManager.LOAD_ORDER`'a koordinatör ekler; raporda belirt.
6. **Örnek görevler** (sistemi göstermek için, metinler kısa yer tutucu): Bölüm 1 "İlk Sığınak": iki duvar ve kule kur, ilk geceyi geç, ödül `set_chapter 2`. Bir yan görev: "40 yiyecek biriktir". Oyun açılışında Bölüm 1 kendiliğinden başlar.
7. `tests/test_gorev.gd`: her hedef türü, ön şartlar ve auto_start, ödüller (bayrak, bölüm, kaynak), diyalog isteği ve seçim kaydı, belge bulma, kayıt/yükleme.

## Kapsam dışı
Görev ekranı, diyalog kutusu, HUD görev satırı (R yapacak); hikâye metinlerinin tamamı (Q).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/M-gorev-RAPOR.md`, dal gönderildi.

# R. Arayüz 3

**Dal:** `bolum/arayuz3` · **GDD:** 15 (özellikle 15.3, 15.4), 11.4

Önce oku: `docs/MIMARI.md` (Hikâye ve Teknoloji sözleşmeleri, Araç), `docs/KARARLAR.md`, `docs/ART-BIBLE.md`, raporlar `K-arayuz2-RAPOR.md`, `M-gorev-RAPOR.md`, `N-teknoloji-RAPOR.md`, `P-dunya2-RAPOR.md`. Mevcut arayüz: `scripts/ui/hud.gd`, `management_menu.gd`, `game_over.gd`, `ui_style.gd` (aynı stili kullan).

Q (hikâye içeriği) aynı anda geliştiriliyor; diyalog, görev ve belge verisini M'nin API'sinden oku, örnek veriyle test et. Hedef Android dokunmatik, 640x360: her düğme en az 32 px yüksek, metin okunur.

## Yapılacaklar
1. **Diyalog kutusu:** `EventBus.dialogue_requested(DialogueData)` dinler; **kuyruk** (aynı anda birden çok istek gelebilir, sırayla gösterilir). Konuşan adı + metin + yer tutucu portre; dokununca ilerler; `choices` varsa düğmeler. Bitince `EventBus.dialogue_finished(id, choice)` (seçenek yoksa -1). `pauses_game` ise oyunu duraklatır (kutu `PROCESS_MODE_ALWAYS`). Dokunmatik kontroller kutu açıkken engellenir.
2. **Görev ekranı** (GDD 15.4; yönetim menüsüne yeni sekme): aktif ana görev ve hedefleri (`progress`), yan görevler, tamamlananlar. **Belgeler** alt sekmesi: `QuestManager.documents()` listesi ve okuyucu (kaydırılabilir metin).
3. **HUD görev satırı:** aktif ana görevin etkin hedefi ve ilerlemesi (ör. "Kasaba'da 3 kişiyi kurtar 1/3"); `quest_progressed/started/completed` ile güncellenir. Görev bitince kısa bildirim.
4. **İnşaat/Geliştirme ekranı** (GDD 15.3): binalar sekmesinde her bina için seviye, sonraki seviye maliyeti ve etkisi, "Geliştir" düğmesi (`BuildSite.next_level_data/can_upgrade/start_upgrade/is_upgrading/level`, `BuildingData.max_level`). Eksik kaynak ya da araştırma nedeni gösterilir.
5. **Araştırma ekranı:** dallara göre teknoloji ağacı (`ResearchManager`: `branches/research_in_branch/status/block_reason/start/cancel/active_progress`, `ResearchTree.branch_title`). Durumlar renkle (kilitli/uygun/sürüyor/bitti), aktif araştırmanın ilerleme çubuğu, masa yoksa uyarı.
6. **Araç yolculuk seçimi:** araçtaki "Sür" noktasına dokununca hedef listesi açılır (bölge adı, yakıt maliyeti, gidilemiyorsa nedeni); seçilince `travel_to`. P'nin yön tabelası (`Selector`) kaldırılır ya da gizlenir; bunun için `scripts/world/vehicle/` ve `scenes/world/vehicle/` içinde küçük değişiklik yapabilirsin, `tests/test_dunya2.gd` beklentilerini de buna göre güncelle ve raporda yaz.
7. **Final ekranı:** `EventBus.story_ending_reached(ending_id, title, epilogue)` → kararan ekran, başlık, sonsöz metni (kaydırılabilir), `GameState.stats` özeti; "Yeni Oyun" ve "Devam Et" (serbest oyun) düğmeleri.
8. `tests/test_arayuz3.gd`: diyalog kuyruğu (iki istek arka arkaya, sırayla, `dialogue_finished` doğru id ve seçimle), duraklatma, görev ekranı ve HUD satırının sinyallerle güncellenmesi, belge okuyucu, geliştirme ve araştırma düğmelerinin doğru API'yi çağırması, araç hedef listesi, final ekranı.

## Kapsam dışı
Hikâye metinleri (Q), yeni oyun mekaniği. Gerçek görseller (yer tutucu stil `ui_style.gd`).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/R-arayuz3-RAPOR.md`, dal gönderildi. Cihazda denenmedi diye belirt.

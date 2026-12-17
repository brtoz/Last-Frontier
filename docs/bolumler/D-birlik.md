# D. Birlikler

**Dal:** `bolum/birlik` · **GDD:** 2, 6 (6.1, 6.2, 6.5, 6.6), 9.1, 18.1 (Birlikler, Savaş)

Önce oku: `docs/MIMARI.md` (özellikle "İnşa ve işçi akışı", "Hasar ve hedefleme", "Birlik yönetimi sözleşmesi"), `docs/KARARLAR.md`, raporlar `docs/bolumler/B-insa-RAPOR.md` ve `C-zombi-RAPOR.md`.

## Yapılacaklar
1. Birlik temel sahnesi (`scenes/units/`, `scripts/ai/units/`): `CharacterBody2D`, katman 3 (units), maske yalnızca 1 (world). Duvarların içinden geçer (Kingdom tarzı). `units` grubu, "HealthComponent" alt düğümü. Rol (`Const.ROLE_WORKER` / `ROLE_SOLDIER`) çalışma anında değişebilir; görsel rengi role göre değişir (renkler `assets/palette/palette.md`).
2. Durum makinesi (GDD 6.5): en az Idle, Moving, Working, Returning, Defending, Fighting, Dead. Ölünce `EventBus.unit_died`, kendini siler (GDD 6.6).
3. **İşçi:** gündüz `JobBoard.claim_nearest(self, pos, [Job.Type.BUILD])` ile iş alır, hedefe yürür, her kare `job.add_work(delta * çalışma_hızı)`. İş yoksa yerleşim merkezinde (x ≈ 0) bekler. Gece başlayınca işi `JobBoard.release()` ile bırakıp merkeze döner; gündüz devam eder. Ölürse işi bırakır.
4. **Asker:** C'nin `AttackComponent` ve `Targeting` parçalarını kullanır (`scripts/combat/`, C raporundaki örnek). Menzilli saldırı (tahmin: 120-160 px). Savunma noktası: varsa `Watchtower.all(get_tree())` içinden kulenin `get_defend_position()`'ı, yoksa/yeterli değilse sol ve sağ duvarların iç tarafı; askerler iki yöne dengeli dağılır. Gündüz merkez çevresinde devriye (basit gidip gelme). Mühimmat MVP'de yok.
5. `UnitManager` (`scenes/systems/unit_manager.tscn` → `test_map.tscn` `Systems` altına): `docs/MIMARI.md` → Birlik yönetimi sözleşmesindeki API'yi ve sinyalleri tam olarak uygular. Başlangıç birlikleri (tahmin: 2 işçi + 1 asker) `data/units/` içindeki veriden gelir.
6. **Kurtarma:** haritanın uzak kısımlarına (merkezden 700+ px) 3-4 hayatta kalan (`Interactable`, prompt "Kurtar") yerleştir (`Units` kapsayıcısında veya kendi kapsayıcında). Etkileşimde işçi olarak katılır, `EventBus.survivor_rescued` ve `unit_spawned` yayılır. Kurtarılmadan önce zombiler onlara saldırmaz.
7. `test_map.tscn` içindeki üç `BuildSite` örneğinde `debug_auto_build`'i kapat (artık işçiler inşa eder). Bu ortak dosyada izin verilen ek değişikliktir.
8. Kayıt sözleşmesi: `UnitManager` `saveable` olur; birliklerin rolü, konumu, canı ve kurtarılmış hayatta kalanlar kaydedilip geri yüklenebilmeli.
9. `tests/test_birlik.gd`: işçinin işi alıp bitirmesi, gece işi bırakması, askerin menzildeki zombiye saldırması, rol değişimi ve sayılar, kurtarma, ölüm.
10. Kontrol: `tools/check.sh`, `tools/test.sh` TEMİZ. Ek olarak, test haritasında hızlandırılmış bir gece çalıştırıp askerlerin zombi öldürdüğünü gözle (geçici betik, commit'leme) ve raporda sonucu yaz.

## Kapsam dışı
Doktor, mühendis, yaralanma/iyileşme, moral, mühimmat, birlik işe alma maliyeti (MVP sonrası). Yönetim arayüzü (E).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.

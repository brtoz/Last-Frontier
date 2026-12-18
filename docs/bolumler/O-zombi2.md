# O. Yeni Zombiler ve Zorluk

**Dal:** `bolum/zombi2` · **GDD:** 9.2, 9.4, 4.2, 4.3

Önce oku: `docs/MIMARI.md` (Hikâye sözleşmesi → zombi bayrakları), `docs/KARARLAR.md` (1-3, 22, 27), `docs/HIKAYE.md`, raporlar `C-zombi-RAPOR.md`, `J-birlik2-RAPOR.md`, `L-kesif-RAPOR.md`, `ENTEGRASYON-ASAMA5-A.md`.

M, N ve P aynı anda geliştiriliyor; onların dosyalarına dokunma.

## Yapılacaklar
1. **Brute** (`data/zombies/brute.tres` + gerekiyorsa davranış): yavaş, çok yüksek can, binalara ağır hasar, birliklere düşük öncelik. Yer tutucu görsel daha büyük.
2. **Spitter:** menzilli saldırı (mermi/asit topu yer tutucu), duvarın arkasındaki birlikleri ve binaları hedefleyebilir (GDD 9.2); duvara yaklaşmadan belli mesafede durur. `scripts/combat/` altındaki hedefleme ve saldırıyı yeniden kullan.
3. **Denek 0** (Special Infected): `denek0_gecesi` bayrağı konduktan sonraki gece dalgaya katılır; çok güçlü, özel bir yeteneği var (ör. kükreyince yakındaki zombileri hızlandırır ya da duvarı iterek geçer; birini seç, raporda yaz). Ölünce `denek0_olduruldu` bayrağını koy.
4. **Final gecesi:** `final_gecesi` bayrağı varsa o gece en büyük dalga (her iki yönden, tüm türler); dalga temizlenince `final_gecesi_tamam`.
5. **Zorluk ölçeklemesi** (GDD 4.3: yalnız can artırarak değil):
   - Gün ve `StoryState.chapter`'a göre zombi sayısı, tür karışımı (Runner, Brute, Spitter oranı), iki yönden geliş oranı ve dalga içinde birden çok grup.
   - Değerler `data/zombies/wave_config.tres`'de.
   - Aşama 5 simülasyonu oyunun 7. gecede kolaylaştığını gösterdi; 8. günden sonra baskı artmalı.
6. **Uzak bölge karşılaşmaları:** tehlike seviyesi 3+ olan bölgelerde (Sanayi, Şehir Merkezi, Yer Altı) karşılaşma gruplarına Brute/Spitter (`data/encounters/`). Dolaşan zombiler yalnızca oyuncuyu hedefler (KARARLAR 22): bunu bozma.
7. `tests/test_zombi2.gd`: Brute bina hasarı, Spitter menzil ve duvar arkasını vurma, Denek 0'ın bayrakla gelmesi ve ölünce bayrak koyması, final gecesi bayrağı, tür karışımının gün/bölümle değişmesi. Mevcut `test_zombi.gd` ve `test_kesif.gd` geçmeye devam etmeli.

## Kapsam dışı
Zombi sprite'ları, ses.

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor `docs/bolumler/O-zombi2-RAPOR.md`, dal gönderildi.

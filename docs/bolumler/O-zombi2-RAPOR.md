# O. Yeni Zombiler ve Zorluk: Rapor

**Dal:** `bolum/zombi2` · **Durum:** görev tanımındaki 7 madde tamam · `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ · **Cihazda denenmedi.**

## Ne yapıldı
### Türler (`data/zombies/`, `ZombieStats` yeni alanlar)
| | can | hız | hasar | bekleme | menzil | not |
|---|---|---|---|---|---|---|
| Brute (`brute.tres`) | 400 | 22 | 14 (binaya ×4 = 56) | 2.2 | 18 | birlik/oyuncuyu yalnız 24 px'te fark eder (düşük öncelik), görsel 22x36 |
| Spitter (`spitter.tres`) | 45 | 30 | 7 | 2.4 | 150 | menzilli, asit topu mermisi |
| Denek 0 (`denek0.tres`) | 1500 | 32 | 28 (binaya ×3) | 1.8 | 20 | kükreme, ölünce `denek0_olduruldu` |

Yeni `ZombieStats` alanları (varsayılanlar eski davranışı korur): `building_damage_mult`, `unit_detect_range`, `ranged`, `hold_distance`, `projectile_speed`, `roar_interval/radius/speed_mult/duration`, `death_flag`.

- **Brute:** önünde duvar varsa duvara dayanıp ağır vurur; birliklere yalnız çok yakınken yönelir.
- **Spitter** (`zombie.gd` → `_think_ranged`): menzildeki birlik/oyuncuyu (duvarın arkasında olsa da) önce, yoksa menzildeki en yakın binayı vurur. Bina hedefken `hold_distance` (100 px) mesafede durur, duvara dayanmaz. Mermi `AcidProjectile` (`acid_projectile.gd`, yer tutucu kare), hedefe uçup varınca hasar verir; duvara takılmaz.
- **AttackComponent** (O'nun klasörü, geriye uyumlu): `building_multiplier`, `deferred_damage` + `fired` sinyali, `damage_against(hedef)`.
- **Denek 0 yeteneği (seçim): kükreme.** Her 10 sn'de 350 px içindeki dolaşmayan zombileri 6 sn boyunca ×1.6 hızlandırır (`Zombie.roar()`, `roared` sinyali). Seçenek olan "duvarı iterek geçme" yapılmadı.

### Dalga ölçeklemesi (`WaveConfig`, `wave_config.tres`, `WaveManager`)
Dalga artık bir **plan**: `build_plan(gün, bölüm, final, denek0, pencere)` her zombi için `{stats, side, time}` üretir.
- **Sayı:** `4 + 2·(gün−1) + 2·max(gün−8, 0) + 1·bölüm`, en çok 60 (8. günden sonra artış hızlanır).
- **Tür karışımı:** Runner eskisi gibi (gün 2'den). Brute: 5. gün **ya da** bölüm 3'ten; Spitter: 8. gün **ya da** bölüm 5'ten; oranlar günle/bölümle artar (Brute en çok %25, Spitter %22). Brute/Spitter Walker payından alınır, toplam hep dalga boyuna eşit.
- **Yön:** zıt yönden gelen pay `0.30 + 0.03·(gün−1) + 0.02·bölüm`, en çok 0.5. Birincil yön günle değişir.
- **Grup:** `1 + (gün−1)/4`, en çok 4 grup; gruplar gece penceresine yayılır, aralarında ara olur.
- Hepsi `data/zombies/wave_config.tres` içinde. Can artışı yok.

### Hikâye gecelerine bağlanma (bayraklar `StoryState`'ten)
- `denek0_gecesi` varsa ve `denek0_olduruldu` yoksa her gece dalgaya **bir** Denek 0 eklenir (pencerenin ortasında). Ölünce `denek0_olduruldu` konur ve bir daha gelmez.
- `final_gecesi` varsa ve `final_gecesi_tamam` yoksa o gece **final dalgası**: 80 zombi, 4 grup, iki yönden eşit, tüm türler (Walker 25, Runner 20, Brute 16, Spitter 16 civarı), Denek 0 hâlâ gerekiyorsa o da. Dalga temizlenince (hepsi öldürülünce) `final_gecesi_tamam` konur, ardından `wave_cleared` yayılır.

### Keşif karşılaşmaları (`data/encounters/`, `encounter_point.gd`)
`EncounterConfig.brute_ratio / spitter_ratio` (tehlike indeksli): tehlike 3, 4, 5'te grubun Brute ve Spitter payı (%25-30). Tehlike 0-2 değişmedi. Dolaşan zombiler yine yalnız oyuncuyu hedefler (KARARLAR 22; testle doğrulandı).

## Nasıl test edildi
`tests/test_zombi2.gd`: tür verisi; Brute bina hasar çarpanı ve duvarda gerçek hasar; Brute'un birliğe düşük önceliği; Spitter'ın duvarın arkasındaki birliği vurması (duvar sağlam kalır) ve tek hedef duvarken `hold_distance`'ta durması; dolaşan Spitter/Brute'un birliği hedeflememesi; Denek 0'ın bayrakla gelmesi, tek olması, `wave_started` sayısı, ölünce bayrak, öldükten sonra gelmemesi; kükremenin etkisi; final dalgası (boyut, tüm türler, iki yön, `final_gecesi_tamam`, sonrasında normal dalga); gün/bölüme göre karışım, 8. gün sonrası artış, yön oranı, grup sayısı; karşılaşma tehlike seviyeleri. `test_zombi`, `test_kesif` ve diğerleri geçiyor. **Cihazda denenmedi.**

## Bilinen eksikler
- Görseller yer tutucu; Brute/Denek 0'ın can çubuğu, ses, animasyon yok. Asit topu kare.
- Denek 0 bir gece öldürülmezse bayrak kaldığı sürece her gece geri gelir (karar, aşağıda).
- Denge değerleri tahmin; 7-12. gün zorluğu simülasyon botuyla ayrıca doğrulanmalı (entegrasyon).
- Spitter yer tutucu mermisi hedefi güdümlü izler (kaçırmaz).

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- Yeni sınıf: `AcidProjectile`. Yeni veri: `brute.tres`, `spitter.tres`, `denek0.tres`. `WaveConfig` API'si genişledi (`wave_size(gün, bölüm)`, `composition`, `final_composition`, `group_count`, `second_side_ratio`); eski çağrılar (`wave_size(gün)`) çalışır.
- **Q (hikâye):** `denek0_gecesi` ve `final_gecesi` bayraklarını konunca **o anki gece değil sonraki gece** etkilenir. Final tamamlanınca `final_gecesi_tamam` konur; final sırasında gün doğarsa dalga temizlenmiş sayılmaz, bayrak konmaz ve `final_gecesi` sürdüğü için ertesi gece final tekrarlanır.
- **P:** bölge `danger_level` 3+ ise karşılaşma gruplarına Brute/Spitter otomatik girer (Askerî dahil, tehlike 3).
- **K (arayüz):** `wave_started(gün, sayı)` sayısı artık Denek 0'ı da içerir. Yeni sinyal EventBus'a eklenmedi.
- Brute/Spitter/Denek 0 `zombies` grubunda, `Zombie` sınıfındadır; mevcut hedefleme ve askerler aynen çalışır.

## Kararlar, onay bekliyor
1. Denek 0 yeteneği: kükreme (yakındaki zombileri hızlandırır).
2. Denek 0, öldürülene kadar her gece gelir (Q bayrağı sonraki gecede "tüketmek" isterse `clear_flag(&"denek0_gecesi")` yeter).
3. Final gecesinde zombiler gün doğumunda çekilir; temizlenmezse final ertesi gece tekrarlanır.
4. Brute 5. günde/3. bölümde, Spitter 8. günde/5. bölümde başlar; 8. günden sonra dalga büyümesi hızlanır.
5. Brute birlik/oyuncu algısı 24 px (tüm "birlik/oyuncu" hedefleri için).
6. Karşılaşma tehlike 3 grubunda (Askerî) 1 Brute + 1 Spitter + 1 Runner + 1 Walker: Askerî önceki aşamadan zorlaştı.

# J. Birlikler Genişlemesi

**Dal:** `bolum/birlik2` · **GDD:** 6 (6.1-6.6), 9.1 · **Plan:** `PLAN-ASAMA5.md`

Önce oku: `docs/MIMARI.md` ("Birlik yönetimi sözleşmesi", "Depo ve tüketim", "İş türleri"), `docs/KARARLAR.md` (özellikle 7-10, 18, 19), rapor `D-birlik-RAPOR.md` (birlik sistemi senin temelin; kodu D yazdı, artık sana ait).

Çekirdekte hazır: roller `Const.ROLE_DOCTOR`, `Const.ROLE_ENGINEER`; `Survivor.role` (kurtarılan bu rolle katılır); `Job.Type.REPAIR/CLEAR/PRODUCE`, `job.required_role`; sinyaller `unit_injured`, `unit_healed`, `food_distributed`.

I (ekonomi) ve H (dünya) aynı anda geliştiriliyor. Hastane binası ve üretim işleri I'den, engel işleri H'den gelecek; onlara yalnızca MIMARI'deki sözleşmelerle bağlan (`Job` türleri, gruplar), bulunamazlarsa hata verme.

## Yapılacaklar
1. **Roller:** `UnitManager.ROLES` dört rolü içersin; `get_counts`, `change_role`, `can_change_role` dört rolle çalışsın (sözleşme imzaları değişmez). Hangi dönüşümlere izin verildiğine karar ver (öneri: doktor ve mühendis yalnızca kurtarılarak gelir, işçi↔asker serbest) ve raporda yaz. Rol başına renk (palet).
2. **İşçi işleri:** işçiler `BUILD`, `REPAIR`, `CLEAR`, `PRODUCE` işlerini alır; öncelik sırasına karar ver (öneri: BUILD > REPAIR > CLEAR > PRODUCE). Gece `PRODUCE` ve `CLEAR` bırakılır.
3. **Onarım (GDD 6.1, 6.4):** hasarlı binalar için `Job.Type.REPAIR` işi ilan eden bir sistem (`scripts/ai/units/` altında, binaların `HealthComponent`'ini izler). Onarım odun harcar (tahmin), gündüz yapılır. Mühendis daha hızlı onarır.
4. **Mühendis:** `required_role = ROLE_ENGINEER` işleri yalnız o alır (çekirdek zaten süzer); diğer zamanlarda işçi gibi çalışır.
5. **Yaralanma (GDD 6.5-6.6):** birliğin canı eşik altına düşünce (tahmin %35) `Injured` durumuna geçer, `EventBus.unit_injured`; savaşmaz/çalışmaz, yerleşim merkezine (varsa Hastaneye) çekilir. Can sıfırsa ölüm aynen sürer.
6. **Doktor:** gündüz ve gece yaralıyı tedavi eder: yanına gider (ya da Hastanede çalışır), ilaç harcar (`RES_MEDICINE`, tahmin: tedavi başına 1), canı yeniden doldurur, `EventBus.unit_healed`. İlaç yoksa yavaş, ilaçsız iyileştirme. Hastane binası I'den: I'nin raporunu bekleme, bina grubunu/sınıfını varsayılan bir adla ara, bulamazsan yerleşim merkezini kullan; raporda nasıl bağladığını yaz.
7. **Açlık (KARARLAR #19):** `food_distributed(fed, hungry)` gelince `hungry` kadar birliği o gün "aç" işaretle (seçim kuralına karar ver, öneri: en son katılanlar). Açlar o gün daha yavaş çalışır ve daha az hasar verir; ertesi gün doyarsa düzelir. Açlıktan ölüm yok.
8. **Mühimmat (GDD 9.1):** asker her atışta `ResourceManager.spend({Const.RES_AMMO: 1})`; başarısızsa menzili kısa, hasarı düşük yakın dövüşe geçer.
9. Kayıt sözleşmesi: yaralı/aç durumları ve yeni roller kaydedilip yüklenmeli.
10. `tests/test_birlik2.gd`: dört rol sayıları ve dönüşüm kuralları, rol şartlı iş, onarım işi ve odun harcaması, yaralanma eşiği ve çekilme, doktor tedavisi (ilaçlı/ilaçsız), açlık etkisi ve ertesi gün düzelmesi, mühimmat tüketimi ve yakın dövüşe geçiş, kayıt gidiş-dönüşü.
11. Kontrol: `tools/check.sh`, `tools/test.sh` TEMİZ (mevcut `test_birlik.gd` dahil; davranışı değiştiren testleri gerekçesiyle güncelle).

## Kapsam dışı
Moral (GDD 6.6 "etkileyebilir": sonraya), hastalık/enfeksiyon (GDD 6.3: sonraya), jeneratör ve elektrik, arayüz (K).

## Bitti ölçütü
`tools/check.sh` ve `tools/test.sh` TEMİZ, rapor yazıldı, dal gönderildi.

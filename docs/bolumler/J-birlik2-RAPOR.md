# J. Birlikler Genişlemesi: Rapor

**Dal:** `bolum/birlik2` · **Durum:** görev tanımındaki 11 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TEMİZ (iki kez art arda) · **cihazda denenmedi**

D'nin birlik sistemi genişletildi; aynı işi yapan yeni bir sistem yazılmadı. UnitManager sözleşmesinin imzaları değişmedi.

## Ne yapıldı

| Dosya | İçerik |
|---|---|
| `scripts/ai/units/unit.gd` | Dört rol, iş önceliği ve öncelikli işe geçme, mühendis davranışı, doktor davranışı, yaralanma (`State.INJURED`), açlık, mühimmat ve yakın dövüş. |
| `scripts/ai/units/unit_manager.gd` | `ROLES` dört rol, dönüşüm kuralları, hasta atama (`claim_patient`), bakım noktası (`care_x`, `hospital_x`), açlık (`food_distributed`), yaralı askerlerin savunmadan çıkarılması, kayıtta yeni alanlar. |
| `scripts/ai/units/repair_manager.gd` (yeni) | `RepairManager`: hasarlı binalar için `Job.Type.REPAIR` ilan eder, odun harcar. `scenes/systems/unit_manager.tscn` içinde `UnitManager/RepairManager` alt düğümü (test haritasına dokunulmadı). |
| `scripts/ai/units/unit_stats.gd`, `unit_setup.gd` | Yeni denge değerleri (aşağıda). `.tres` dosyaları varsayılanları kullanıyor. |
| `tests/test_birlik2.gd` (yeni) | 9 test grubu. |
| `tests/test_birlik.gd` | Güncellendi (aşağıda gerekçe). |

### 1. Roller
- `UnitManager.ROLES = [worker, soldier, doctor, engineer]`. `get_counts()` dört anahtarı her zaman içerir (yaralılar kendi rollerinde sayılır).
- **Dönüşümler (karar):** işçi ↔ asker serbest. Doktor ve mühendis yalnızca kurtarılarak gelir, başka role çevrilmez; hiçbir rol doktora/mühendise çevrilmez. (`UnitManager.ROLE_CHANGES`.)
- Seçim önceliği: işsiz işçi / savaşmayan asker, yaralı en son, eşitlikte merkeze en yakın.
- Renkler (Art Bible 3.3): işçi `#9a7448` + `#f5c542` baret, asker `#4f86b8` + `#7f93a0` kask, doktor `#f2ead8` (paper) + `#d6453d` başlık (kırmızı haç yerine), mühendis `#c4622d` (turuncu) + `#f5c542`. Yaralı birliğin görünümü koyulaşır (`injured_tint`).
- Kurtarılan hayatta kalan `Survivor.role` rolüyle katılır (önceden de böyleydi; artık doktor/mühendis gerçekten davranıyor).

### 2. İşçi işleri ve öncelik
- İşçi ve mühendis `BUILD > REPAIR > CLEAR > PRODUCE` sırasıyla iş alır (`UnitStats.job_priority`). Her öncelik için ayrı `JobBoard.claim_nearest` çağrılır.
- Elinde daha düşük öncelikli iş varken (ör. hiç bitmeyen `PRODUCE`) daha öncelikli bir iş açılırsa, yoklamada (0,3 sn) eskisini bırakıp yeniye geçer.
- Gece bütün işler bırakılır (D'nin davranışı; `PRODUCE` ve `CLEAR` dahil). Onarım da yalnız gündüz yapılır.
- I'nin `PRODUCE` işlerinin hedefi `WorkPoints/SlotN` noktası; işçi oraya yürür, sorunsuz.

### 3. Onarım (`RepairManager`)
- 0,5 sn'de bir `buildings` grubunu tarar. Canı azami canın %90'ının (`repair_below`) altına düşen ve en az 1 odun varken her bina için tek bir `REPAIR` işi ilan eder. İş miktarı = eksik can / `hp_per_work` (10).
- `job.progressed` ile bina iyileşir; her `hp_per_wood` (20) can için 1 odun ilerledikçe ödenir. Odun biterse iş iptal edilir, odun gelince yeniden ilan edilir.
- Bina yıkılırsa iş iptal edilir. Onarım işleri kaydedilmez: yüklemeden sonra hasarlı bina için yeniden ilan edilir; bina canı B'nin `BuildSite` kaydında zaten var.
- Mühendis onarımı `engineer_repair_mult` (2) kat hızlı yapar.

### 4. Mühendis
- `required_role = engineer` işleri yalnız o alır (çekirdek süzüyor). Ayrıca mühendis, kendine özel açık bir iş varsa sıradan işlerden **önce** onu alır, sıradan bir işteyken böyle bir iş açılırsa ona geçer (`JobBoard.open_jobs()` üzerinden en yakını seçip `job.worker` atar; `claim_nearest` rol önceliği veremediği için).
- Özel iş yokken işçi gibi çalışır.

### 5. Yaralanma
- Can, azami canın %35'ine (`injury_ratio`) ya da altına düşünce `injured = true`, `EventBus.unit_injured`. İşini/hastasını bırakır, saldırmaz, `State.INJURED` olur ve bakım noktasına çekilir.
- **Bakım noktası:** Hastane varsa yatak noktası, yoksa yerleşim merkezi (birliğin kişisel bekleme yeri).
- Yaralı hâlâ `units` grubundadır: zombiler saldırabilir, can sıfırsa ölüm aynen sürer.
- Can `recover_ratio`'ya (%100) dönünce iyileşir, `EventBus.unit_healed`, rolüne döner.
- Yaralı askerler savunma dağılımına ve tek-asker kararına (KARARLAR #8) katılmaz; yaralanma/iyileşmede dağılım yeniden hesaplanır.
- **Dinlenme (karar):** doktor bakmıyorsa yaralı bakım noktasında saniyede 0,2 can kazanır (GDD 6.5 "Resting"). Doktorsuz bir yerleşimde yaralılar sonsuza dek işe yaramaz kalmasın diye; ~1 gün sürer.

### 6. Doktor ve Hastane
- Gündüz ve gece çalışır. `UnitManager.claim_patient(doktor)` kimse bakmayan en yakın yaralıyı verir (doktor kendine bakamaz). Doktor yaralının yanına gider (`treat_reach` 14 px) ve tedavi eder.
- Tedavinin başında `ResourceManager.spend({medicine: 1})`; başarılıysa saniyede 8 can, ilaç yoksa saniyede 2 can. İlaçsız tedavi sırasında ilaç gelirse harcanır ve hızlanır. İlaç yaralanma başına bir kez harcanır (`medicated`).
- Yaralı yokken doktor Hastanenin doktor noktasında, Hastane yoksa merkezde bekler. Başka iş almaz.
- **Hastaneye nasıl bağlandı:** sınıf adına doğrudan bağımlılık yok (I'nin dalı ayrı). `UnitSetup.hospital_group` (`hospitals`) grubundaki düğümler, bulunamazsa `buildings` grubunda `data.id == UnitSetup.hospital_id` (`hospital`) olan binalar aranır. Doktor noktası `get_doctor_position()` ya da `DoctorPoint` alt düğümü, yaralı yeri `get_bed_position()` ya da `BedPoint`; ikisi de yoksa bina konumu. Birden çok Hastane varsa merkeze en yakını. I'nin raporundaki `Hospital` sınıfıyla (grup `hospitals`, `get_doctor_position()`, `get_bed_position()`) birebir uyumlu. Hastane yoksa hata vermez, merkezi kullanır. `doctor_slots()` kullanılmıyor (doktor sayısını sınırlamaya gerek görülmedi).

### 7. Açlık
- `food_distributed(fed, hungry)` gelince bütün birlikler doyar, sonra **en son katılan** `hungry` birlik o gün aç olur (`Unit.join_index`; kayıtta sıra korunur).
- Açlar: iş hızı (inşa, onarım, üretim, tedavi) ×0,5, hasar ×0,5. Bir sonraki dağıtımda doyarsa düzelir. Açlıktan ölüm yok.

### 8. Mühimmat
- Asker her menzilli atışta `ResourceManager.spend({ammo: 1})`. Mühimmat yoksa yakın dövüş: hasar 4, menzil 18 px, bekleme 1 sn; atış izi çizilmez, mühimmat harcanmaz. Mühimmat gelince menzilliye döner.

### 9. Kayıt
`unit_manager` kaydındaki her birlik artık `{"role", "x", "y", "health", "injured", "medicated", "hungry"}` taşır; liste katılım sırasındadır. Dört rol yüklenir. Yüklemede `unit_spawned`, `unit_injured`, `unit_healed` yayılmaz. Eski kayıtta `injured` yoksa eşik altındaki can yaralı sayılır.

## Nasıl test edildi
- `tests/test_birlik2.gd`:
  1. dört rol sayıları, izinli/izinsiz 12 dönüşüm, rol renkleri, doktor/mühendisin savaşmaması, doktor adayının doktor olarak kurtarılması;
  2. mühendis işini işçinin alamaması, mühendisin kendine özel işi daha yakın sıradan işten önce alması, işçi yokken mühendisin işçi gibi çalışması;
  3. PRODUCE → CLEAR → BUILD geçişleri, BUILD bitince CLEAR'a dönüş, gece CLEAR/PRODUCE bırakılması ve üretimin durması, gündüz geri dönüş;
  4. onarım: sağlam binaya iş yok, odunsuz iş yok, REPAIR işi, işçinin onarıp canı doldurması, harcanan odun = ⌈eksik/20⌉, odun bitince durma (tek odunluk onarım), yıkılan binanın işinin kalkması, mühendisin 2 kat hızlı onarması;
  5. yaralanma eşiği (üstünde yok, altında var), `unit_injured`, saldırmama, savunmadan çıkma, işi bırakma, merkeze ve Hastane yatağına çekilme, Hastane noktalarının bulunması, yaralının ölebilmesi;
  6. doktor: gece hastayı üstlenme, ilaçlı tedavi, can dolması, `unit_healed`, tedavi başına 1 ilaç, ilaçsız yavaş tedavi, ilaç gelince harcanıp hızlanma, doktorun kendine bakamaması;
  7. açlık: en son katılan 2 birlik, yarı hasar, yarı iş hızı (gerçek işte ölçüldü), ertesi gün düzelme;
  8. mühimmat: atış başına 1, son mühimmat, yakın dövüşe geçiş ve kısa menzil, yakın dövüş hasarı ve mühimmat harcamaması, mühimmat gelince menzilliye dönüş;
  9. kayıt: JSON gidiş-dönüşü, dört rol, yaralı/ilaç/açlık, yüklemede sinyal yok, katılım sırasının korunması, eski kayıt.
- `tests/test_birlik.gd` güncellendi: (a) `get_counts()` artık dört anahtar döndürdüğü için `{W: 2, S: 1}` karşılaştırmaları `_cnt(2, 1)` (doktor/mühendis 0) oldu; (b) askerler mühimmat harcadığı için test başında mühimmat veriliyor (önceki testlerin kaynak durumuna bağlı kalmasın); (c) "MVP dışı rol" mesajı yeni kurala göre yeniden adlandırıldı. Davranış beklentileri değişmedi.
- `tools/check.sh` TEMİZ; `tools/test.sh` iki kez TEMİZ (sondaki ObjectDB uyarısı önceden de var).
- **Geçici simülasyon** (commit'lenmedi): gerçek `test_map.tscn`, `--fixed-fps 60`, gündüz `time_scale` 8; başlangıç birliklerine 1 doktor + 1 mühendis, 200 odun, 1 ilaç eklendi, inşa noktaları başlatıldı. 3 gün/gece boyunca betik hatası yok. Askerler 1. gece 4, 2. gece 4 zombi öldürdü; 40 mühimmat 2. gecenin sonunda bitti (≈5 atış/öldürme). 3. gece mühimmatsız yakın dövüş Walker'ları durduramadı, birlikler yaralandı ve öldü. (Bu dalda I'nin Mühimmat Atölyesi yok; bkz. denge notu.)
- **Cihazda denenmedi.**

## Bilinen eksikler
- Bir onarım işinde tek işçi çalışır (JobBoard tasarımı).
- Yaralılar merkeze çekilir; zombiler merkeze ulaşırsa yaralılar savunmasızdır. Doktor gece de hastaya gider, kendini korumaz.
- Doktor yaralı yokken boş bekler (Hastane iş ilan etmiyor; I raporu).
- Hastalık/enfeksiyon, moral yok (kapsam dışı). Can çubuğu, yaralı/aç göstergesi yok (K).
- Yaralı yürüme hızı normal (ayrı bir yavaşlama yok).

## Çekirdek değişiklik istekleri
Yok.

## Diğer bölümlerin bilmesi gerekenler
- **Yeni sinyal yok.** Kullanılan: `unit_injured(unit)`, `unit_healed(unit)` (birlik kendisi yayar), `food_distributed` (dinlenir), D'nin sinyalleri aynen. `population_changed(counts)` artık dört anahtar taşır.
- **K (arayüz):** `get_counts()` dört rol; `can_change_role` yalnız işçi↔asker için true. Ek yardımcılar (sözleşme dışı, imzalar değişmedi): `UnitManager.get_injured() -> Array`, `get_hungry() -> Array`; birlikte `unit.injured`, `unit.hungry`, `unit.melee`, `unit.state == Unit.State.INJURED`. Yönetim ekranı şu an doktor/mühendisi sayısı > 0 iken gösteriyor, dönüşüm butonları yalnız işçi↔asker (uyumlu).
- **I (ekonomi):** `Hospital` grup/yöntem adlarıyla bağlanıldı (yukarıda). İşçiler artık `PRODUCE` alıyor; mühendisler `required_role = engineer` işleri alıyor.
- **H (dünya):** işçiler `CLEAR` alıyor.
- **Koordinatör (entegrasyon):** H, I ve J birleşince test haritasındaki `debug_auto_produce` (I), `debug_auto_clear` (H) ve mühendis isteyen noktalardaki `debug_auto_build` (I) kapatılabilir; aksi hâlde iş sahipsizken otomatik ilerleme sürer (çift sayım yok, ama işçisiz de ilerler).
- **Sınıflar:** yeni `RepairManager` (`UnitManager/RepairManager`, `job_for(building)`, `scan()`). Yeni grup yok.

## Kararlar, onay bekliyor
1. **Dönüşümler:** yalnız işçi ↔ asker; doktor/mühendis yalnız kurtarılarak gelir ve çevrilmez.
2. **İş önceliği** `BUILD > REPAIR > CLEAR > PRODUCE`, daha öncelikli iş açılınca elindekini bırakır; mühendis kendine özel işleri her şeyden önce alır.
3. **Onarım:** %90 canın altında ilan, 10 can/iş birimi, 20 can/odun, odun bitince durur. Mühendis 2 kat hızlı.
4. **Yaralanma** %35'te, iyileşme %100'de. **Dinlenme iyileşmesi** 0,2 can/sn (doktorsuz yerleşim için; GDD 6.5 "Resting").
5. **Tedavi:** yaralanma başına 1 ilaç, 8 can/sn; ilaçsız 2 can/sn. Doktor yaralı yokken başka iş yapmaz.
6. **Açlık:** en son katılanlar aç kalır; iş hızı ve hasar ×0,5.
7. **Yakın dövüş:** hasar 4, menzil 18 px, bekleme 1 sn (menzilli: 12 / 140 / 1).
8. **Denge notu:** başlangıç 40 mühimmatı simülasyonda 2. gece bitti; mühimmatsız yakın dövüş Walker'a karşı çok zayıf. Mühimmat Atölyesi (I) erken kurulamazsa 3. gece kayıp büyük. Entegrasyondan sonra simülasyonla yeniden bakılmalı (başlangıç mühimmatı, atölye üretimi ya da yakın dövüş hasarı).
9. Doktor başlık rengi kırmızı (`#d6453d`, Art Bible'da "kötü/tehlike" rengi). Art Bible doktor için kırmızı haç istiyor; yer tutucuda haç yerine başlık kırmızı. Sanat gelince haça dönmeli.

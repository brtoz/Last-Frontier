# Bölme Planı: Aşama 9 (GDD Eksikleri, sürüm 1.1.0)

Durum: **onaylandı** (2026-12-19). Aşama 0 ve Dalga A tamam (main, KARARLAR 64–65). Dalga B entegre edildi (`entegrasyon/asama9-b`, ENTEGRASYON-ASAMA9-B.md); main onayı ve ekonomi denge kararı bekleniyor.

Kapsam: 1.0.0'dan sonra GDD'de olup oyunda olmayan maddeler. Kullanıcı hepsini istedi (KARARLAR 56–63):
- Moral (GDD 6.6)
- Hastalık/enfeksiyon (6.3)
- Hava koşulları (4.3, 14.1)
- Gizli alanlar ve nadir ekipman (3.4)
- Yeni binalar: Kışla, Odun Atölyesi, Metal Atölyesi, İlaç Deposu, Tamir İstasyonu, Jeneratör, Karargâh (8.2)
- Nüfus sınırı
- Oyuncu dayanıklılığı ve taşıma kapasitesi (5.3)
- Ara sahneler ve ses kayıtları (11.4)
- Küçük düzeltmeler:
  - Game Over'da "tamamlanan görevler" satırı (5.4)
  - Resting, Following ve Repairing birlik durumları (6.5)
  - Bölgesel yükleme (17.6)

Bu belgedeki sayılar başlangıç değerleridir. Bölümler `data/` içinde tutar; denge B3'te bota göre ayarlanır.

## Aşama 0: Ortak temel (koordinatör)
Sözleşmeler `MIMARI.md`'ye yazılır. Bölümler yalnızca bunlara dayanır.

**`Settlement` autoload** (`scripts/core/settlement.gd`):
- `morale: float` (0–100, başlangıç 60) ve `add_morale(delta, reason)`.
- `morale_tier()`: düşük < 30, normal, yüksek > 75.
- `population_cap()`: Karargâh seviyesinden okunur. Karargâh yokken 10.
- `can_accept_survivor()`.
- Sinyaller: `morale_changed(value, tier)`, `population_cap_changed(cap)`.
- Kayda girer.

**`Weather` autoload** (`scripts/core/weather.gd`):
- `current: StringName`: `clear`, `rain` ya da `fog`.
- `forecast`: ertesi günün havası, bir gün önceden bilinir.
- Gün doğumunda zar atılır. Veri: `data/weather/weather.tres`.
- Sinyal: `weather_changed(kind)`. Kayda girer.

**`Equipment` autoload** (`scripts/core/equipment.gd`):
- `has(id)`, `grant(id)`, `owned()`.
- Etkileri `TechManager.modifier()` gibi `Equipment.modifier(key)` ile okunur.
- Sinyal: `equipment_found(id)`. Kayda girer.

**Ortak değiştirici kanalı:**
- Moral, hava ve ekipman etkileri tek noktadan okunur: `TechManager.modifier(key)` bu üç kaynağın çarpanlarını da katar.
- Böylece birim ve bina kodu tek bir çağrıyla hepsini alır.

**EventBus yeni sinyaller:**
- `unit_infected(unit)`, `unit_cured(unit)`.
- `player_stamina_changed(value, max)`.
- `bag_changed(contents, capacity)`, `bag_deposited(contents)`.
- `cutscene_started(id)`, `cutscene_finished(id)`.
- `secret_found(region_id, secret_id)`.

**Kayıt:**
- `LOAD_ORDER`'a `settlement`, `weather`, `equipment` ve `bag` girer.
- 1.0.0 kayıtları yeni alanlar olmadan da açılmalı (varsayılan değerlerle). Bunun için bir test yazılır.

## Dalga A (paralel, 4 oturum)

| Bölüm | Dal | Kapsam |
|---|---|---|
| A1. Moral ve Sağlık | `bolum/moral-saglik` | Bkz. A1 maddeleri. |
| A2. Binalar ve Nüfus | `bolum/binalar2` | Bkz. A2 maddeleri. |
| A3. Oyuncu: Koşu ve Çanta | `bolum/oyuncu2` | Bkz. A3 maddeleri. |
| A4. Hava, Gizli Alanlar, Ekipman | `bolum/hava-gizli` | Bkz. A4 maddeleri. |

### A1. Moral ve Sağlık
**Moral olayları** (KARARLAR 56):
- Birlik ölümü −8.
- Aç gün −5.
- Kayıpsız gece +4.
- Kurtarma +3.
- Görev tamamlama +2.
- Yağmurlu gün −1.

**Moral etkileri:**
- İş hızı: düşük ×0,85, yüksek ×1,10.
- Hasar: düşük ×0,9, yüksek ×1,05.
- Kimse yerleşimi terk etmez.

**Enfeksiyon** (KARARLAR 57):
- Zombi saldırısıyla yaralanan birlik %25 olasılıkla enfekte olur.
- Spitter isabeti %35 olasılıkla enfekte eder.
- Enfekte birlik çalışmaz ve savaşmaz.
- Doktor + 1 ilaç ile tedavi edilir. Hastane bunu hızlandırır.
- Tedavisiz 3 gün doğumu geçerse ölür.
- Ölümden bir gün önce uyarı verilir.

**Birlik durumları:**
- `RESTING`: gece sonrası ya da yaralandıktan sonra kısa dinlenme.
- `FOLLOWING`: asker, gündüz duvar dışına çıkan oyuncuya bir mesafeden eşlik eder. Ayar yönetim ekranındaki "Eşlik" seçeneğiyle açılır. Varsayılan kapalı.
- `REPAIRING`: onarım işinin kendi durumu.

**Sahiplik:** `scripts/ai/units/`, `data/units/`. Moral olaylarını `Settlement`'e bağlayan küçük eklemeler.

### A2. Binalar ve Nüfus
**Binalar** (KARARLAR 61). Her birinin Pixelbolt çizimi var, ışık katmanı X2 düzeninde.

| Bina | Ne yapar |
|---|---|
| Kışla | İşçiyi askere çevirme buraya bağlanır. Askerlere +%10 hasar verir (seviye 2: +%20). |
| Odun Atölyesi | İşçi çalışırsa her gün doğumunda odun üretir. |
| Metal Atölyesi | İşçi çalışırsa her gün doğumunda metal üretir. |
| İlaç Deposu | İlaç kapasitesini artırır. |
| Tamir İstasyonu | Gündüz hasarlı binaları yavaşça kendi onarır. Mühendis kurar. |
| Jeneratör | Gün başına 2 yakıt harcar. Çalışırken atölyelere +%15 hız ve gece ışıkları verir. Mevcut "jeneratör" araştırma bakımıyla birleştirilir (çakışma raporlanır). |
| Karargâh | Başlangıçta seviye 1 olarak kurulu gelir. Nüfus sınırı 10 / 16 / 24 (KARARLAR 63). |

**Nüfus sınırı:**
- Sınır doluyken normal hayatta kalan kurtarılamaz. İstem "Yer yok: Karargâh'ı geliştir" der.
- Hikâye karakterleri (Kemal, Leyla, Selim, Erdem) sınırı aşabilir. Hikâye kilitlenmez.

**Yerleşim:**
- Yeni inşa noktaları `test_map` → `BuildSites`'a eklenir.

**Sahiplik:** `scripts/buildings/`, `scenes/buildings/`, `data/buildings/`, `assets/buildings/`, `art/pixelbolt/buildings/`. İstisna: `test_map` → `BuildSites`.

### A3. Oyuncu: Koşu ve Çanta
**Koşu** (KARARLAR 59):
- Joystick %85'ten fazla itilince koşar, hız ×1,6.
- Dayanıklılık 100. Koşarken saniyede 20 azalır, dururken ya da yürürken saniyede 12 dolar.
- Sıfıra inince 2 saniye koşamaz.
- `run` animasyonu zaten var.

**Çanta:**
- Toplanan kaynaklar çantaya girer, kapasite 20 birim.
- Yerleşim alanına (duvarların içi) girince depoya geçer: `bag_deposited`.
- Çanta doluyken "Çanta dolu" istemi çıkar ve toplanamaz.
- Görev ödülleri, depo (cache) ödülleri ve hikâye ödülleri çantayı atlar, doğrudan stoğa girer.

**HUD:**
- Joystick yanında dayanıklılık halkası ve çanta göstergesi. Bunlar dokunmatik kontrollerin parçasıdır.

**Görev sayımı:** Kaynak toplama görevleri depoya teslimde sayılır. M/Q görev verisiyle uyum denetlenir.

**Sahiplik:** `scripts/player/`, `scenes/player/`, `scripts/ui/touch_controls/`, `scenes/ui/touch_controls/`, `scenes/world/pickups/` (çantaya yönlendirme).

### A4. Hava, Gizli Alanlar, Ekipman
**Hava** (KARARLAR 58):
- 3. günden sonra her gün %20 yağmur, %12 sis olasılığı.
- Final ve Denek 0 gecesinde sis yok.
- Yağmur: iş hızı ×0,85. Görselde yağmur parçacıkları ve karanlık filtre. Hazır yağmur sesi bağlanır.
- Sis: gece asker menzili ×0,75. Görselde sis katmanı.
- Bir gün önceden HUD uyarısı verilir; çizimi B1 yapar, A4 sinyali verir.

**Gizli alanlar** (KARARLAR 60):
- Başlangıç dışındaki 8 bölgenin her birinde bir gizli oda.
- Çatlak duvar ya da kilitli kapak. Etkileşimle açılır; bazılarında mühendis ya da bir ekipman gerekir.
- İçinde bir nadir ekipman, bir miktar kaynak ve bazen ek belge bulunur.

**Ekipman (8 adet, kalıcı):**

| Ekipman | Etkisi |
|---|---|
| Fener | Oyuncunun gece görüşü |
| Büyük Çanta | Çanta +10 |
| Dürbün | Asker menzili +%10 |
| Alet Çantası | İnşa ve onarım +%15 |
| Sağlam Botlar | Dayanıklılık +40 |
| Sahra Çantası | Tedavi hızı +%25 |
| Gaz Maskesi | Spitter enfeksiyonu yarıya iner |
| Telsiz Yükselticisi | Gece dalgasının yönü önceden görünür |

Ekipman adları ve etkileri oturumda kesinleşir; listede değişiklik olursa rapora yazılır.

**Sahiplik:** `scripts/visual/weather*`, `data/weather/`, `scenes/world/regions/` (yalnız `Secrets` kapsayıcısı), `scripts/world/secrets/`, `scenes/world/secrets/`, `data/equipment/`, `assets/environment/` (gizli oda çizimleri).

## Dalga B (Dalga A birleştikten sonra, 3 oturum)

| Bölüm | Dal | Kapsam |
|---|---|---|
| B1. Arayüz 4 ve Çeviri | `bolum/arayuz4` | Bkz. B1 maddeleri. |
| B2. Ara Sahneler ve Ses Kayıtları | `bolum/ara-sahne` | Bkz. B2 maddeleri. |
| B3. Performans ve Denge | `bolum/denge2` | Bkz. B3 maddeleri. |

### B1. Arayüz 4 ve Çeviri
- HUD: moral simgesi, hava ve yarının hava tahmini, nüfus/sınır.
- Yönetim ekranı:
  - Moral ayrıntısı ve son olaylar.
  - Enfekte birlikler ve kalan gün.
  - Yeni binaların üretim bilgisi.
  - Askerler için "Eşlik" ayarı.
- Yeni "Ekipman" sayfası: bulunanlar ve bulunmayanlar ("?" ile gösterilir).
- Game Over ve sonsöz ekranına "Tamamlanan görevler" satırı.
- Yeni sistemler için ipuçları.
- Bütün yeni metinlerin `en_ui.po` ve `en_content.po` çevirisi. Sözlüğe uyulur.

### B2. Ara Sahneler ve Ses Kayıtları
**Ara sahneler** (KARARLAR 62): 5 adet.
- Açılış.
- İlk büyük saldırı (bölüm 3).
- Yer altı tesisi (bölüm 8).
- İki final.

**Ara sahne biçimi:**
- 3–5 Pixelbolt panosu, yazı ve yavaş kaydırma.
- Dokununca ilerler. "Geç" düğmesi var.
- Bir kez gösterilir; ayarlardan tekrar izlenebilir.

**Ses kayıtları:**
- 8–10 adet teyp ve telsiz kaydı.
- Metinleri oturum yazar (HIKAYE'ye uygun, kısa).
- Seslendirmeyi koordinatör ElevenLabs ile Türkçe ve İngilizce üretir. Önce örnekler kullanıcı onayına sunulur.
- Oyunda altyazıyla çalınır. Belge listesinde dinlenebilir.

**Sahiplik:** `scripts/story/cutscene*`, `scenes/story/`, `data/story/cutscenes/`, `data/story/recordings/`, `art/pixelbolt/cutscenes/`, `assets/story/`.

### B3. Performans ve Denge
**Bölgesel yükleme** (GDD 17.6):
- Oyuncudan uzak bölgelerin görsel ve işlem yükü kapatılır, yaklaşınca açılır.
- Kayıt davranışı değişmez.
- Bench sahnesiyle önce/sonra ölçülür.

**Denge:**
- Yeni sistemlerle bot simülasyonları: zorla/teslim, yardım ve varsayılan yollar.
- Moral, enfeksiyon ve hava değerleri ayarlanır.
- Hedef: ölüm sayısı 1.0.0'dan belirgin kötüleşmesin.

**Sahiplik:** `scripts/perf/`, `tools/bench/`, `data/` (sayılar). İstisna: `region_manager.gd` (koordinatör onayıyla).

## Son (koordinatör)
- Entegrasyon, `check.sh` ve `test.sh`, botlar, ekran görüntüleri.
- Sürüm 1.1.0 (kod 5), APK ve AAB.
- Mağaza metinlerinde "Yenilikler".

## Riskler ve notlar
- **Çanta değişikliği temel döngüyü etkiler:**
  - Kaynak toplama görevleri, toplama ipuçları ve bot sürücüsü (`sim_story.gd`) teslimde sayıma uyarlanır. A3 bunları raporlar.
  - Bot sürücüsünü koordinatör günceller.
- **Nüfus sınırı:** Hikâye kurtarmaları ve "kayıpsız" görevleri hiçbir durumda kilitlenmemeli. A2 bunun için test yazar.
- **Eski kayıtlar:** 1.0.0 kayıtları açılmalı.
  - Karargâh eski kayıtta yoksa seviye 1 olarak eklenir.
  - Çanta boş başlar.
- **Jeneratör:** Mevcut "jeneratör" araştırmasındaki yakıt bakımıyla aynı şeyi iki kez yapmamalı. A2 tek modele indirir.
- **Değiştirici kanalı:** Moral, hava ve ekipman çarpanları `TechManager.modifier` üzerinden toplanır. Bölümler doğrudan birbirinin dosyasına yazmaz.
- **ElevenLabs kredisi:** Ses kayıtları (TR+EN) kredi harcar. Önce örnek ve tahmini maliyet kullanıcıya sunulur.
- **Çeviri:** Dalga A metinleri Türkçe yazılır; çeviriler B1'de toplu yapılır. Dalga A'da `test_dil_arayuz` STRICT denetimi B1'e kadar yeni anahtarlar için uyarı verebilir. Koordinatör geçici olarak izin listesi tutar.
- **Cihaz testi:** Hâlâ yapılmadı (KARARLAR 54). 1.0.0 ile ya da 1.1.0 öncesinde yapılması önerilir.

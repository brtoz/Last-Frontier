# U. Ses: Rapor

Dal: `bolum/ses`. Cihazda denenmedi (yalnızca masaüstü ekransız test). `tools/check.sh` ve `tools/test.sh` TEMİZ.

## Ne yapıldı
- **AudioManager** (`scripts/audio/audio_manager.gd`, API korunarak): SFX/arayüz için oyuncu havuzu (`max_voices` 32; biten oyuncu yeniden kullanılır); müzik, ortam ve hava (yağmur) için çapraz geçiş (`music_fade_sec` 2.5, `ambience_fade_sec` 3.0, `@export`); aynı karede aynı kimlik+kanal çiftinin çoklanması engeli; kamerası `max_hear_distance` (560 px) uzaktaki 2B seslerin çalınmaması; duraklatmada SFX ve ortamın durması, müzik ve arayüz seslerinin sürmesi. Yeni API: `set_night_ambience(bool)`, `set_weather(id)`, `resolve_ambience_id()`, `active_count()`, `channel_gains/channel_playing` (test), sinyaller `sound_requested`, `sound_played`. MP3/Ogg müzik ve ortam akışları kodla döngüye alınır.
- **AudioDirector** (`scripts/audio/audio_director.gd`, `scenes/systems/audio_director.tscn`, `test_map` → `Systems/AudioDirector`): EventBus olaylarını seslere bağlar (inşaat başladı/bitti, bina yıkıldı, kurtarma, zombi ve Denek 0 ölümü, dalga uyarısı, birlik yaralandı/öldü/iyileşti, oyuncu hasar/ölüm, görev başladı/bitti/başarısız, belge, diyalog açıldı, araştırma, araç yolculuğu, engel/bölge açıldı, depo, yükseltme, gün doğumu/gece, Game Over, final).
- **Olayı olmayan sesler** düzenleyiciden alınır, başka betik değişmedi: adım (oyuncu hızından, `step_interval` 0.36 sn), atış/yakın dövüş/zombi saldırısı/Spitter tükürüğü (`AttackComponent.attacked`, düğüm eklenince bağlanır), Denek 0 kükremesi (`Zombie.roared`), arayüz düğmeleri (her `BaseButton`, `ui_click`). Tek istisna: `scripts/economy/resource_pickup.gd` içine tek satır `AudioManager.play_sfx("sfx_gather_<tür>")` (kaynak toplamada olay yoktu; `resource_changed` üretimle de tetiklendiği için kullanılmadı).
- **Müzik**: `menu, day, night, story, final`. Öncelik: final > hikâye > gece > gündüz. Final: `final_gecesi` bayrağı olan gece (`final_gecesi_tamam` olana dek) ve final ekranı. Hikâye: seçenekli (karar) diyalog açıkken ve `denek0_gecesi` olan gece (`denek0_olduruldu` olana dek). Game Over'da müzik söner. Ana menüde W, `AudioManager.set_music(&"menu")` çağırır.
- **Ortam**: `region_entered` ile bölge ortamı; gece `amb_night` (`<bölge>_night` varsa o); yağmur `AudioDirector.rain` (`@export`, varsayılan kapalı).
- **Ses tablosu**: `scripts/audio/sound_catalog.gd` kimlik/tarif kaynağı; `data/audio/sound_bank.tres` bundan üretildi (tüm kimlikler dosyasız `SoundEntry`, müzik ve ortam eşlemeleri dolu).
- `tests/test_ses.gd`: tablo içeriği, dosyasız sessizlik, havuz, eşzamanlı ve aynı kare sınırı, uzak ses, müzik crossfade, ortam/gece/yağmur, olay→ses eşlemesi, müzik durumları, bölge→ortam, düğme sesi, duraklatma, Settings düzeyleri.

## Ses dosyaları (koordinatör için)
Dosyalar `assets/audio/<sfx|music|ambience>/` altına; `data/audio/sound_bank.tres` içindeki ilgili `SoundEntry.streams` dizisine atanır (birden çok dosya = rastgele varyant). Müzik ve ortam MP3/Ogg olmalı (kod döngüler; WAV için içe aktarmada döngüyü aç). Sütun "Eş." = eşzamanlı sınır.

### Efektler (SFX)
| Kimlik | Eş. | Tarif |
|---|---|---|
| `sfx_build_start` | 3 | ahşaba çekiç vuruşu ve testere, inşaat başlangıcı, 0.5 sn |
| `sfx_build_done` | 2 | bina tamamlanışı: ahşap çıtırtısı ve kısa umutlu tını, 0.8 sn |
| `sfx_building_collapse` | 2 | bina çöküşü: kırılan kereste, enkaz gümbürtüsü, 1.2 sn |
| `sfx_obstacle_cleared` | 1 | yolu kapatan enkazın çekilip temizlenmesi, 1 sn |
| `sfx_region_unlocked` | 1 | yeni bölge açıldı: kısa, gerilimli ama umutlu tını, 0.8 sn |
| `sfx_cache_open` | 2 | terk edilmiş deponun paslı kapağı, menteşe gıcırtısı, 0.7 sn |
| `sfx_gather_wood` | 2 | odun toplama: balta darbesi ve kütük sesi, 0.4 sn |
| `sfx_gather_metal` | 2 | hurda metal toplama: tıngırtı, 0.4 sn |
| `sfx_gather_food` | 2 | yiyecek: konserve ve çuval hışırtısı, 0.4 sn |
| `sfx_gather_ammo` | 2 | mühimmat kutusu açma ve mermi şıngırtısı, 0.4 sn |
| `sfx_gather_medicine` | 2 | ilaç: hap şişesi ve kutu sesi, 0.4 sn |
| `sfx_gather_fuel` | 2 | yakıt: bidon ve sıvı çalkantısı, 0.5 sn |
| `sfx_rescue` | 1 | kurtarma: kısa, sıcak, umut veren iki notalık tını, 0.8 sn |
| `sfx_unit_hurt` | 3 | birlik yaralandı: kısa erkek/kadın acı nidası, 0.4 sn |
| `sfx_unit_death` | 2 | birlik öldü: boğuk acı ve düşüş, 0.8 sn |
| `sfx_unit_healed` | 2 | yara sarma: kısa yumuşak tını, 0.5 sn |
| `sfx_player_hurt` | 2 | oyuncu yaralandı: kısa acı nidası, 0.4 sn |
| `sfx_player_death` | 1 | oyuncu ölümü: ağır düşüş sesi, 1 sn |
| `sfx_step` | 2 | toprak zeminde tek ayak adımı, 0.15 sn (birkaç varyant iyi olur) |
| `sfx_rifle_shot` | 6 | tüfek atışı, kısa ve kuru, 0.4 sn |
| `sfx_melee_hit` | 4 | yakın dövüş darbesi: küt vuruş, 0.25 sn |
| `sfx_zombie_attack` | 4 | zombi pençe/ısırık saldırısı, 0.4 sn |
| `sfx_spitter_spit` | 3 | Spitter asit tükürmesi: ıslak fışkırma, 0.5 sn |
| `sfx_zombie_death` | 4 | zombi ölümü: boğuk inleme ve yere düşüş, 0.7 sn |
| `sfx_denek0_roar` | 1 | Denek 0 kükremesi: derin, çatlak, korkutucu, 2 sn |
| `sfx_denek0_death` | 1 | Denek 0 ölümü: uzun, derin çığlık ve çöküş, 2.5 sn |
| `sfx_wave_warning` | 1 | dalga uyarısı: uzaktan siren/boru, gergin, 2.5 sn |
| `sfx_quest_start` | 1 | görev başladı: kısa not tınısı, 0.6 sn |
| `sfx_quest_done` | 1 | görev tamamlandı: iki notalık yükselen tını, 0.8 sn |
| `sfx_quest_fail` | 1 | görev başarısız: alçalan donuk tını, 0.8 sn |
| `sfx_document` | 1 | belge bulundu: kâğıt hışırtısı, 0.6 sn |
| `sfx_dialogue_open` | 1 | diyalog açıldı: telsiz klik ve hışırtısı, 0.4 sn |
| `sfx_research_done` | 1 | araştırma bitti: elektronik bip dizisi, 1 sn |
| `sfx_upgrade` | 2 | bina yükseltildi: metalik ve tok onay sesi, 0.7 sn |
| `sfx_vehicle_travel` | 1 | araç yolculuğu: motor çalışması ve uzaklaşma, 2.5 sn |
| `sfx_dawn` | 1 | gün doğumu: birkaç kuş cıvıltısı ve hafif rüzgâr, 1.5 sn |
| `sfx_nightfall` | 1 | gece bastı: uzaktan uluma ve alçak drone, 1.5 sn |
| `sfx_game_over` | 1 | Game Over: yavaşça sönen alçak drone, 3 sn |
| `sfx_ending` | 1 | final ekranı açılışı: ağır, duygusal tek vuruş ve yankı, 3 sn |

### Arayüz
| Kimlik | Eş. | Tarif |
|---|---|---|
| `ui_click` | 3 | arayüz düğmesi: kısa mekanik tık, 0.1 sn |

### Müzik (durum → kimlik: menu, day, night, story, final)
| Kimlik | Eş. | Tarif |
|---|---|---|
| `music_menu` | 1 | ana menü: sade, kasvetli piyano ve pad, ~90 sn döngü |
| `music_day` | 1 | gündüz: sakin, melankolik akustik gitar ve pad, ~120 sn döngü |
| `music_night` | 1 | gece: gergin, alçak drone ve seyrek vurmalı, ~120 sn döngü |
| `music_story` | 1 | hikâye anı: ağır, duygusal yaylılar, ~90 sn döngü |
| `music_final` | 1 | final: yükselen, kararlı yaylılar ve vurmalı, ~120 sn döngü |

### Ortam (bölge → kimlik; `night` gece, `rain` yağmur)
| Kimlik | Eş. | Tarif |
|---|---|---|
| `amb_wind` | 1 | Başlangıç yerleşimi: hafif rüzgâr, uzaktan metal gıcırtısı, ~40 sn döngü |
| `amb_town` | 1 | Terk edilmiş kasaba: rüzgâr, savrulan kâğıt ve tabela gıcırtısı, ~40 sn döngü |
| `amb_forest` | 1 | Orman: yaprak hışırtısı, uzak kuş ve böcek, ~40 sn döngü |
| `amb_military` | 1 | Askerî nokta: rüzgâr, uzaktan elektrik uğultusu, ~40 sn döngü |
| `amb_hospital` | 1 | Hastane: boş koridor yankısı, floresan vızıltısı, damlama, ~40 sn döngü |
| `amb_industry` | 1 | Sanayi: uzak makine uğultusu, metal çınlaması, ~40 sn döngü |
| `amb_underground` | 1 | Yer altı tesisi: havalandırma uğultusu, damlama, ~40 sn döngü |
| `amb_city` | 1 | Şehir merkezi: büyük boş şehir, rüzgâr ve uzak alarm, ~40 sn döngü |
| `amb_shelter` | 1 | Son Sığınak: derin beton uğultusu, uzak jeneratör, ~40 sn döngü |
| `amb_night` | 1 | gece ortamı: cırcır böceği, rüzgâr, uzak uluma, ~40 sn döngü |
| `amb_rain` | 1 | yağmur: orta şiddette sürekli yağmur, ~40 sn döngü |

Bölge eşlemesi: baslangic→amb_wind, kasaba→amb_town, orman→amb_forest, askeri→amb_military, hastane→amb_hospital, sanayi→amb_industry, yeralti→amb_underground, sehir→amb_city, siginak→amb_shelter.

## Bilinen eksikler
- Cihazda denenmedi; gerçek ses dosyası yok, dolayısıyla duyulan denge (ses düzeyleri, `step_interval`, müzik süreleri) dosyalar gelince ayarlanmalı.
- Yağmur için hava olayı yok; `rain` elle açılır.
- Zombi ve birlik türüne göre ayrı atış/inleme sesleri yok (tek ses; ayrım gerekirse tarife eklenir).
- Müzik/ortam döngü noktası dosyaya bağlı; dikişsiz döngü üretimde sağlanmalı.

## Çekirdek değişiklik isteği
Yok. (`scripts/economy/resource_pickup.gd` tek satır, MIMARI'daki "olay sinyali olmayan yerde tek satır" istisnası; B/I bölümü bilsin.)

## Diğer bölümlerin bilmesi gerekenler
- W: ana menüde `AudioManager.set_music(&"menu")`; menüden oyuna geçince `AudioDirector` müziği kendisi ayarlar. Düğmeler otomatik `ui_click` çalar (ayrıca kod gerekmez). Duraklatma menüsünde SFX durur, müzik ve arayüz sesleri sürer.
- Yeni gruplar: `audio_director`. Yeni sinyal eklenmedi.
- `EventBus.game_restart_requested` sahneyi yeniden yükler; `AudioDirector` yeni sahnede yeniden başlar.

## Onay bekliyor (kendi verdiğim kararlar)
1. Kamera uzaklık sınırı 560 px, yürüyüş sesi aralığı 0.36 sn.
2. Müzik önceliği final > hikâye > gece > gündüz; karar diyaloğu ve Denek 0 gecesi hikâye müziği sayılır.
3. Aynı kare sınırı kimlik+kanal çiftine göre (SFX ve arayüz aynı kimliği birlikte çalabilir).
4. Gün doğumu/gece bastı için kısa efekt (`sfx_dawn`, `sfx_nightfall`) ve her düğmeye `ui_click`.
5. Kaynak toplama sesi tek satırla `resource_pickup.gd` içinde.

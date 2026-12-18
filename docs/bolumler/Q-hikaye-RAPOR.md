# Q. Hikâye İçeriği ve Final: Rapor

**Dal:** `bolum/hikaye` · **Durum:** görev tanımındaki 9 madde tamam · `tools/check.sh` TEMİZ · `tools/test.sh` TOPLAM TEMİZ · **cihazda denenmedi**

## Ne yapıldı

| Dosya | İçerik |
|---|---|
| `data/quests/*.tres` | 25 görev: 13 ana (10 bölüm + Karar 1'in iki dalı + son gece), 12 yan görev. M'nin yer tutucuları gerçek metinle değiştirildi. |
| `data/dialogues/*.tres` | 55 diyalog: görev başı/sonu, karakter tanışmaları, iki karar, 10 telsiz yayını (`telsiz_bolum1..10`, konuşan "Telsiz"), final/teslim, yan görev açılışları. |
| `data/quests/documents/*.tres` | 17 belge (aşağıda). M'nin `ornek_karantina_emri` örneği silindi, yerine `karantina_emri`. |
| `data/story/epilogue.tres`, `scripts/story/epilogue_data.gd` | Final başlıkları ve sonsöz parçaları (`EpilogueData`). |
| `scripts/story/story_director.gd`, `scenes/systems/story_director.tscn` | `StoryDirector`: karar sonuçları, final, sonsöz, Leyla bayrağı, telsiz yayınları, görev verisinin anlatamadığı bayraklar. `test_map` → `Systems/StoryDirector`. |
| `scripts/story/story_point.gd`, `scenes/story/story_point.tscn` | `StoryPoint` (Interactable): "bir yerde bir şey yap" adımları (Selim'le konuş, jeneratör, laboratuvar, Erdem'in telsizi, prototip, yayın odası, gözetleme kulesi). |
| `scenes/world/regions/{kasaba,orman,askeri,hastane,sanayi,yeralti,sehir,siginak}.tscn` | Yalnız `StoryMarkers/<işaret>` altına belge (`document_pickup`) ve StoryPoint örnekleri. |
| `scenes/world/test_map.tscn` | `Systems/StoryDirector` ve `Story` kapsayıcısı (Başlangıç belgesi, x = -480). |
| `tests/test_hikaye.gd` | Yaklaşık 720 kontrol (aşağıda). |
| `tests/test_gorev.gd` | **M'nin dosyası, küçük değişiklik:** örnek görev bölümündeki 3 beklenti yeni veriye uyarlandı (belge kimliği `karantina_emri`; Bölüm 1'den sonra açılan yan görev artık "Kasabanın Eczacısı", "Kış Hazırlığı" artık Bölüm 3'ten sonra). Başka bir şey değişmedi. |

## Bölüm bölüm ana görevler

| # | Görev (id) | Hedefler (sırayla) | Ödül |
|---|---|---|---|
| 1 | İlk Sığınak (`bolum1_ilk_siginak`) | 2 duvar → 1 kule → 1 gece | `bolum1_tamam`, bölüm 2 |
| 2 | Hayatta Kalanlar (`bolum2_hayatta_kalanlar`) | Kasaba'ya git → `SurvivorR2`, `kasaba_isci_1`, `kasaba_isci_2` kurtar → Depo kur | 10 yiyecek, `bolum2_tamam`, bölüm 3 |
| 3 | İlk Büyük Saldırı (`bolum3_buyuk_saldiri`) | Duvarı 2. seviyeye güçlendir → 4 asker (`dort_asker`) → 5. gecenin sabahı (`besinci_gece`) | `bolum3_tamam`, bölüm 4 |
| 4 | Kasabanın Sırları (`bolum4_kasabanin_sirlari`) | Kasaba'da 3 belge (Atlas irsaliyesi, karantina emri, muhtarın notu) → Orman enkazı | `bolum4_tamam`, bölüm 5 |
| 5 | Askerî Bölge (`bolum5_askeri_bolge`) | Köprü → Kemal'i kurtar → komutanlık kayıtları (Kemal tanışma diyaloğu) | **`askeri_kayitlari`**, bölüm 6 |
| 6 | İpuçları (`bolum6_ipuclari`) | Hastane kapısı → Leyla'yı kurtar → SINIR-7 dosyası (Leyla tanışma) → yerleşime dön | `bolum6_tamam`, bölüm 7 |
| 7 | Büyük Topluluk (`bolum7_buyuk_topluluk`) | Sanayi barikatı → Selim'le konuş (StoryPoint) → **Karar 1** | `bolum7_karar` |
| 7a | Selim'in Topluluğu (`bolum7_yardim`, `karar1_yardim`) | Kampa 15 yiyecek + 6 ilaç teslim (StoryPoint) → 15 zombi | **`anahtar_kart`**, `selim_muttefik`, 20 metal + 8 yakıt, bölüm 8 |
| 7b | Zorla Alınan Kart (`bolum7_zorla`, `karar1_zorla`) | Sanayi yönünden gelen saldırı gecesini atlat | bölüm 8 (kart karar anında verilir) |
| 8 | Yer Altı Tesisi (`bolum8_yeralti`, `anahtar_kart`) | Güvenlik kapısı → jeneratör (4 yakıt, StoryPoint) → laboratuvar kayıtları (StoryPoint) → yerleşime kaç | **`yeralti_kayitlari`**, **`denek0_gecesi`**, bölüm 9 |
| 9 | Gerçek (`bolum9_gercek`) | Şehir barikatı → Erdem'in telsizi (StoryPoint + diyalog) | **`erdem_telsizi`**, bölüm 10 |
| 10 | Son Sınır (`bolum10_son_sinir`) | Sığınak kapısı → tedavi prototipi → yayın odası → **Karar 2** | `bolum10_karar` |
| 10a | Son Gece (`bolum10_final_gecesi`, `karar2_yayin`) | `final_gecesi_tamam` | "Yeni Şafak" |

Bölüm geçişlerinin sırası: önceki görevin bitiş diyaloğu, ardından Ece'nin telsiz yayını, ardından yeni görevin başlangıç diyaloğu.

## Kararlar ve final
- **Karar 1** (`choice_1`): `bolum7_buyuk_topluluk` bitince StoryDirector seçimi okur.
  - `help`: `karar1_yardim` konur, 7a açılır, kart görev sonunda gelir.
  - `force`: `karar1_zorla` + `anahtar_kart` hemen, ayrıca `sanayi_saldirisi`. O gece WaveManager'ın planına **sağdan (Sanayi) 6 Walker + 4 Runner + 1 Brute** eklenir (`force_attack`, `@export`). Bir kez olur (`sanayi_saldirisi_yapildi`).
- **Karar 2** (`choice_2`): `bolum10_son_sinir` bitince.
  - `broadcast`: `karar2_yayin` + `final_gecesi` konur (O'nun final dalgası sonraki gece gelir). `final_gecesi_tamam` gelince `story_ending_reached(&"yeni_safak", "Yeni Şafak", sonsöz)` yayılır.
  - `surrender`: `karar2_teslim`, `final_teslim` diyaloğu, hemen `story_ending_reached(&"kapali_kapilar", "Kapalı Kapılar", sonsöz)`. Son savunma yok.
- Final bir kez yayılır (`final_ulasildi` bayrağı, `ending` kayıtta).
- **Sonsöz** paragrafları: giriş (finale göre) → kurtarılan sayısı (`GameState.stats.rescued`; 5'ten az / 5-11 / 12+, metinde sayı yazılır) → Karar 1 (dal × final) → Kemal (yaşıyor / öldü / hiç kurtarılmadı) → Leyla (yaşıyor, finale göre / öldü / kurtarılmadı) → kapanış. Eşikler `epilogue.tres` içinde.

## Belgeler (17) ve yerleri
| Bölge | İşaret | Belge |
|---|---|---|
| Başlangıç | `test_map/Story` (x -480) | Ece'nin telsiz defteri |
| Kasaba | DocSpot1-3 | Atlas irsaliyesi (`atlas_logosu`), Karantina emri, Muhtarın notu |
| Orman | DocSpot1 | Günlük 1/5 |
| Askerî | DocSpot1 | Komutanlık kayıtları |
| Hastane | DocSpot1, 2 | SINIR-7 dosyası, Günlük 2/5 |
| Sanayi | DocSpot1 | Günlük 3/5 |
| Yer Altı | DocSpot1-3, StorySpot2 | Denek 0 raporu, Günlük 4/5, Tesis tahliye emri; Laboratuvar kayıtları (StoryPoint) |
| Şehir | DocSpot1, 2 | Hat komutanlığına emir, Günlük 5/5 |
| Son Sığınak | DocSpot1, StorySpot1 | Nöbet defteri; Tedavi prototipi etiketi (StoryPoint) |

## Yan görevler (12)
HIKAYE örnekleri: Kış Hazırlığı, Kasabanın Eczacısı (`kasaba_doktor`), Gözetleme Kulesi (Orman StoryPoint), Çatlak Duvar (hasarlı duvar tam cana), Kayıpsız Gece, İri Olan (duvar kaybetmeden Brute), Kayıp Atlas Çalışanı (5 parça).
Karakterler: Kemal'in Aracı (`arac_onarildi`), Leyla'nın İlaçları (`ilac_uretimi` araştırması), Fabrika Deposu (Selim; yalnız yardım dalında, 2 Brute), Hattın Son Askerleri (Erdem; 5 Spitter), Denek 0 (Leyla; `denek0_olduruldu`).
**Kış Hazırlığı düzeltmesi:** Bölüm 3'ten sonra açılır; önce Depo'yu 2. seviyeye geliştir, sonra 60 yiyecek (temel kapasite 30 + depo 25 ile 40'a zaten ulaşılıyordu).

## StoryDirector bayrakları
`leyla_katildi` (Leyla kurtarılınca; yüklemede de tamamlanır), `kemal_oldu` / `leyla_oldu`, `karar1_yardim` / `karar1_zorla`, `sanayi_saldirisi(_yapildi)`, `karar2_yayin` / `karar2_teslim`, `final_ulasildi`, `dort_asker` (asker sayısı ≥ 4), `besinci_gece` (6. gün doğunca), `kayipsiz_gece` / `brute_duvarsiz` / `duvar_onarildi` (yalnız ilgili yan görev etkinken).
StoryPoint bayrakları: `orman_kulesi`, `selim_tanisildi`, `selim_ikmal`, `jenerator_calisti`, `lab_kayitlari_alindi`, `erdem_konusuldu`, `tedavi_prototipi`, `yayin_odasi`. Görev ödülleri: `bolumN_tamam`, `bolum7_karar`, `bolum10_karar`, `selim_muttefik`, `atlas_gunlugu_tamam`.

## Kayıt (`story_director`)
`{"broadcasts": [oynatılan bölümler], "ending": "", "tracked": {"kemal": sıra, "leyla": sıra}}`. Kemal ve Leyla'nın birliği, birliklerin katılma sırasındaki yeriyle tutulur (UnitManager birlikleri aynı sırayla yeniden doğurur). Kalan durum `StoryState` bayraklarında.

## Nasıl test edildi
- `tests/test_hikaye.gd` (yaklaşık 720 kontrol; bir beklenti bilerek bozularak testin hatayı yakaladığı doğrulandı):
  - **Bütünlük:** her bölümün ana görevi var, `set_chapter` 1→10 kesintisiz ve hep bir ileri. Ön şart görevleri var. Ön şart ve hedef bayraklarını görev ödülü, StoryPoint ya da bilinen bir sistem koyuyor. Diyaloglar dolu, yer tutucu metin kalmamış. Belgeler var, kurtarılacak kişiler haritada, bölge kimlikleri geçerli. Kararlar 2 seçenekli ve doğru anahtar/değerde. MIMARI bayrakları doğru bölümde. 10 telsiz yayını var, sonsöz verisi dolu.
  - **İki dal uçtan uca** (sinyallerle): yardım + yayın (son gece, `final_gecesi_tamam` → `yeni_safak`, bir kez) ve zor + teslim (kart hemen, ek saldırı bayrağı, misilleme gecesi, `kapali_kapilar`, son gece yok). Diyalog sırası (bitiş, telsiz, başlangıç) da sınanıyor.
  - **Sonsöz:** üç kurtarılan eşiği ve sayı, Kemal/Leyla yaşıyor/öldü/kurtarılmadı, Karar 1 metni, iki finalin girişi.
  - **Leyla ve ölümler**, StoryDirector bayrakları, gerçek `WaveManager` ile ek saldırı (sayı, sağ yön, sıralı plan, bir kez), StoryPoint (gizlilik, bedel, bayrak, belge, diyalog).
  - **Belgelerin yerleşimi:** gerçek bölge sahnelerinde StoryMarkers işaretlerinde, her belge bir kez ve kendi bölgesinde. Günlüğün 5 parçası 5 ayrı bölgede.
  - **Kayıt/yükleme:** JSON üzerinden. Yayınlar, Kemal/Leyla izleme, görev ve bölüm geri geliyor; yüklemeden sonra Karar 1 çalışıyor.
- Ana sahne ekransız (30x hız) çalıştırıldı: `telsiz_bolum1` → `bolum1_baslangic` → görev başlıyor, 2. gün hatasız.
- **Cihazda denenmedi.**

## Onay bekleyen tasarım seçimleri
1. **Salgın/hikâye metinleri:** tüm diyalog, belge ve sonsöz metinleri benim yazdığım taslak (HIKAYE'ye bağlı). Ek ayrıntılar: Denek 0 = tesisin güvenlik görevlisi; yayını Son Sığınak'taki ekip her gece 03:10'da açıyor; Selim'in topluluğu iki yüz kişi.
2. **Bölüm 2:** belirli 3 kişi (`SurvivorR2`, `kasaba_isci_1/2`). Adet tabanlı kurtarma, oyuncu onları Bölüm 1'de kurtarmışsa takılırdı. Eczacı (`kasaba_doktor`) yan göreve ayrıldı.
3. **Bölüm 3:** "duvarları güçlendir" = bir duvarı 2. seviyeye yükseltmek. "5. gece" = 6. günün doğuşu. Oyuncu bu bölüme daha geç gelirse hedef hemen geçer.
4. **Bölüm 6** sonunda "yerleşime dön" hedefi (Leyla'yı getir).
5. **Karar 1 = yardım:** 15 yiyecek + 6 ilaç ve 15 zombi; ödül 20 metal + 8 yakıt + `selim_muttefik`. **Zor:** ek saldırı 6 Walker + 4 Runner + 1 Brute, sağdan. Selim'in yan görevi yalnız yardım dalında açılıyor.
6. **Karar 2 = teslim:** final hemen gelir (teslim diyaloğuyla birlikte).
7. **Jeneratör** 4 yakıt. Laboratuvar kayıtları jeneratörden önce alınamaz.
8. **Kış Hazırlığı:** Bölüm 3 sonrası, Depo 2. seviye + 60 yiyecek. Ödül 3 ilaç + 15 odun.
9. **Yan görev ödülleri ve sonsöz eşikleri** (5 / 12 kurtarılan) tahmin.
10. **Başlangıç belgesi** `test_map/Story` kapsayıcısında: Başlangıç bölgesinde `StoryMarkers` yok ve yeni kapsayıcı açmak P'nin sahnesini değiştirirdi.
11. **StoryPoint**, bedel yetmese de hedeflenir (istem "yetersiz" gösterir, dokunuş bir şey yapmaz).
12. Yan görevlerin çoğunda yalnız açılış diyaloğu var (bitişte HUD/görev ekranı yeter).

## Bilinen eksikler
- **Diyalog kutusu (R) yokken iki karar hedefi ilerlemez.** Bölüm 7 ve 10 R'yi bekler; testte `dialogue_finished` ile simüle ediliyor.
- Aynı anda birden çok `dialogue_requested` yayılır (bitiş + telsiz + başlangıç). **R kuyruğa almalı.**
- Leyla 8-10. bölümler arasında ölürse sonraki diyaloglarda yine konuşur (alternatif konuşan yok). Sonsöz ise doğru ("öldü").
- Kemal öldükten sonra Hastane kapısı başka bir mühendis ister (yoksa Bölüm 6 takılır).
- HIKAYE'deki "açtığı şey" kilitleri (Bölüm 2'de Çiftlik, Bölüm 3'te Araştırma Masası) uygulanmadı. İnşa noktaları B/N'nin; isterlerse `bolum2_tamam`/`bolum3_tamam` bayraklarına bağlayabilirler.
- Ek saldırı, WaveManager'ın herkese açık `plan`/`config` alanlarına ekleme yapıyor (aşağıda O'ya istek). `wave_started` sayısı ek zombileri içermiyor.
- Yüklemede Kemal/Leyla eşleşmesi birliklerin katılma sırasına dayanıyor (UnitManager sırayı koruduğu sürece doğru).
- Görselleri yer tutucu (StoryPoint: direk + sarı levha).

## Çekirdek değişiklik istekleri
1. `SaveManager.LOAD_ORDER`: `"story_director"`, `"player"`'dan sonra ve `"quests"`'ten önce olmalı. Şu an listede olmadığı için `quests`'ten sonra yükleniyor; çalışıyor, ama yüklemede bölüm değişirse yayın listesi geç geliyor.
- EventBus'a yeni sinyal eklenmedi.

## Diğer bölümlere istekler
- **O:** resmî bir ek saldırı API'si, ör. `WaveManager.add_extra(kinds: Dictionary, side: int, delay_frac: float)`, ve ek zombilerin `wave_started` sayısına girmesi. Şimdilik `StoryDirector._add_force_attack` doğrudan `plan`'a ekliyor.
- **D/J (isteğe bağlı):** `Unit` üzerinde kayda giren `survivor_id`. Böylece özel karakter izleme sıra eşleşmesine gerek kalmaz.
- **R:** diyalog kuyruğu; `pauses_game = true` olan `karar1`/`karar2`; final ekranı `story_ending_reached(ending_id, title, epilogue)` (sonsöz paragrafları `\n\n` ile ayrılmış). İsterse `StoryDirector.find(tree).ending_id` ve `last_epilogue`.

## Diğer bölümlerin bilmesi gerekenler
- **Grup** `story_director`, sahne `scenes/systems/story_director.tscn`. API: `character_status(id)`, `epilogue_text(ending_id)`, `ending_title(id)`, `reach_ending(id)`, `apply_choice_1/2(value)`, `play_broadcast(chapter)`, `broadcast(chapter)`.
- **Yeni sınıflar:** `StoryDirector`, `StoryPoint`, `EpilogueData`. Yeni klasörler: `data/story/`, `scenes/story/`, `scripts/story/`.
- **Yeni bayraklar:** yukarıdaki "StoryDirector bayrakları" bölümü (MIMARI ortak bayrak listesine eklenebilir).
- **P:** bölge sahnelerinde yalnız `StoryMarkers/<işaret>/` altına çocuk eklendi (belge ve StoryPoint örnekleri, ext_resource kimlikleri `q_` önekli). Survivors ayarları değişmedi (Selim/Erdem kurtarılamaz kaldı, onlarla StoryPoint üzerinden konuşuluyor).

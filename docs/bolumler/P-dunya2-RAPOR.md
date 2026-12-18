# P. Yeni Bölgeler ve Araç: Rapor

**Dal:** `bolum/dunya2` · **Durum:** görev tanımındaki 6 madde tamam · `tools/check.sh` TEMİZ, `tools/test.sh` TEMİZ (16 test dosyası) · **Cihazda denenmedi.**

## Ne yapıldı
| Dosya | İçerik |
|---|---|
| `scenes/world/regions/{hastane,sanayi,yeralti,sehir,siginak}.tscn` | 5 bölgenin içeriği (aşağıdaki tablo): kaynak noktaları, depolar, karşılaşma noktaları (L'nin `encounter_point.tscn`), hayatta kalanlar, engel, `StoryMarkers`. |
| `scenes/world/regions/region_background.gd` | 5 yeni stil (enum sona eklendi, eski sayılar değişmedi): `HOSPITAL` (çok katlı bloklar, çatıda haç, ambulans), `INDUSTRIAL` (testere dişi çatı, silo, vinç, varil/konteyner), `UNDERGROUND` (kayalık sırt, bunker girişi, havalandırma, güvenlik çiti), `CITY` (gökdelen silueti, yanmış otobüs, sokak lambası), `SHELTER` (karantina duvarı, gözetleme kuleleri, çadırlar). Paletten renkler. |
| `data/regions/{hastane,sanayi,yeralti,sehir,siginak}.tres` | Tehlike (Hastane 2, Sanayi 3, Yer Altı 4, Şehir 5, Sığınak 3), çarpan (1,5 / 1,75 / 2,0 / 2,25 / 1,5), öne çıkan kaynaklar, açılma ipucu. |
| `scenes/world/regions/story_survivor.gd` | `StorySurvivor extends Survivor`: `interact_enabled` kapalıyken etkileşim yok (Selim, Erdem). |
| `scenes/world/regions/askeri.tscn` | `askeri_muhendis` → **`kemal`** (aynı yer ve rol, `StorySurvivor`); `StoryMarkers` (DocSpot1, StorySpot1). |
| `scenes/world/regions/{kasaba,orman}.tscn` | Yalnız `StoryMarkers` eklendi (Kasaba DocSpot1-3: Bölüm 4 belgeleri; Orman StorySpot1: gözetleme kulesi yan görevi, DocSpot1). |
| `scenes/world/regions/baslangic.tscn` | `Vehicle` örneği eklendi (aşağıda). |
| `scripts/world/obstacles/region_obstacle.gd` | `required_flag`, `locked_hint`, `required_role`; `work_required <= 0` anında açılır; maliyetsiz prompt. Geriye uyumlu (varsayılanlar eski davranış). |
| `scenes/world/obstacles/{locked_door,barricade,checkpoint_gate}.tscn` | Kilitli kapı (12 metal, 35 iş, mühendis), barikat (10 odun + 8 metal, 40 iş), kontrol noktası kapısı (maliyetsiz, anında). Bölge sahnelerinde değerler üzerine yazılıyor. |
| `scripts/world/vehicle/vehicle.gd`, `vehicle_point.gd`, `scenes/world/vehicle/vehicle.tscn` | Araç (aşağıda). |
| `tests/test_dunya2.gd` | Aşağıda. |

### Bölge içerikleri (x yerel; bölge sol kenarı + x = dünya)
| Bölge (dünya) | Kaynak noktaları | Depolar | Hayatta kalanlar | Karşılaşma | Engel |
|---|---|---|---|---|---|
| Hastane [-7500, -4000) | 5 ilaç, 3 yiyecek, 2 metal; içeri (sola) gittikçe artar | Acil servis dolabı, Hastane eczanesi | `hastane_isci_1`, **`leyla`** (doktor, kurtarılabilir), `hastane_isci_2` | 3 | `hastane_kapi`: kilitli kapı, sağ sınır (-4024), mühendis CLEAR + 12 metal, bayrak yok |
| Sanayi [6500, 9500) | 4 metal, 3 yakıt, 3 odun | Fabrika deposu, Akaryakıt istasyonu | `sanayi_isci_1`, **`selim`** (kurtarılamaz), `sanayi_isci_2` | 3 | `sanayi_barikat`: sol sınır (6524), `askeri_kayitlari` + 12 odun 10 metal, 45 iş |
| Yer Altı [-10500, -7500) | 3 ilaç, 3 mühimmat, 3 metal | Güvenlik odası, Laboratuvar dolabı | `yeralti_isci_1` | 3 | `yeralti_kapi`: güvenlik kapısı, sağ sınır (-7524), `anahtar_kart`, maliyetsiz, anında |
| Şehir Merkezi [9500, 12500) | 3 yiyecek, 2 ilaç, 2 mühimmat, 2 yakıt, 2 metal | Süpermarket, Polis karakolu | `sehir_isci_1`, `sehir_isci_2`, **`erdem`** (telsiz noktası, kurtarılamaz) | 4 | `sehir_barikat`: sol sınır (9524), `yeralti_kayitlari` + 15 odun 12 metal, 50 iş |
| Son Sığınak [12500, 14500) | 2 yiyecek, 2 ilaç, 2 mühimmat | Sığınak ambarı | `siginak_isci_1` | 2 | `siginak_kapi`: kontrol noktası, sol sınır (12524), `erdem_telsizi`, maliyetsiz, anında |

Karşılaşma kimlikleri `<bölge>_<n>`; grup boyutu L'nin `EncounterConfig`'ine göre tehlikeden gelir (Brute/Spitter eklemek O'nun işi).

### Hikâye işaretleri (`<Bölge>/StoryMarkers/*`, Marker2D; Q belge/karakter koyar)
| Bölge | İşaret | Önerilen kullanım |
|---|---|---|
| Kasaba | DocSpot1-3 | Bölüm 4: terk edilmiş evlerdeki 3 belge |
| Orman | StorySpot1, DocSpot1 | gözetleme kulesi yan görevi; kayıp Atlas çalışanının günlüğü |
| Askerî | DocSpot1, StorySpot1 | komutanlık kayıtları (`askeri_kayitlari`); araç görevi |
| Hastane | DocSpot1, DocSpot2, StorySpot1 | SINIR-7 dosyası; Leyla (StorySpot1 = Leyla'nın yeri) |
| Sanayi | StorySpot1, StorySpot2, DocSpot1 | Selim'in yeri; topluluk kampı (Karar 1); belge |
| Yer Altı | DocSpot1-3, StorySpot1, StorySpot2 | laboratuvar kayıtları; jeneratör (yakıt); laboratuvar (`yeralti_kayitlari`) |
| Şehir Merkezi | StorySpot1, DocSpot1, DocSpot2 | Erdem'in telsizi (`erdem_telsizi`); belgeler |
| Son Sığınak | StorySpot1, StorySpot2, DocSpot1 | tedavi prototipi; final (Karar 2); belge |

### Araç (`Vehicle`)
- Tek düğüm, Başlangıç bölgesinin içinde (yerleşimi içeren bölge hiç devre dışı kalmaz; noktaları uzak bölgelerde de çalışır). Dört `VehiclePoint` (Interactable, `top_level`, dünya koordinatında):
  - **Wreck** (x = 5350, Askerî): "Onar: Hurda araç (20 metal, 6 yakıt)". Maliyet ödenir, `Job.Type.BUILD` + `required_role = engineer` panoya. İptal edilirse iade. İş bitince `arac_onarildi` bayrağı, hurda kaybolur, araç yerleşimde görünür. Bayrak dışarıdan konursa (Q/hata ayıklama) araç da hazır olur, iş kalkar.
  - **Drive** (x = -300, sol duvar ile Depo arasında): "Sür: Kasaba (1 yakıt)". Gece "Araç: yalnız gündüz", yakıt yoksa "(N yakıt eksik)"; bunlarda dokunuş bir şey yapmaz.
  - **Selector** (x = 15, Çiftlik ile Mühendislik Atölyesi arası, yön tabelası): "Hedef: Kasaba (1/3) ›", her dokunuşta sıradaki hedef.
  - **ReturnPoint**: varış bölgesinin girişinde; "Dön: Yerleşim (N yakıt)".
- Hedefler: açık ve yerleşimi içermeyen bölgeler, yakından uzağa. Giriş: bölgenin yerleşime bakan sınırından 140 px içeri (engel alanının dışı). Oyuncu girişin 24 px içine konur, kamera yumuşatması sıfırlanır, `RegionManager.refresh()`.
- Yakıt (tek yön): `ceil(|giriş - park| / 1500 × TechManager.modifier(&"vehicle_fuel_cost"))`, en az 1. Haritada: Orman/Kasaba 1, Hastane/Askerî 3, Sanayi 5, Yer Altı 6, Şehir 7, Sığınak 9. Dönüş aynı maliyet.
- `EventBus.vehicle_traveled(region_id)` gidişte hedefle, dönüşte `&"baslangic"` ile yayılır.
- API (R için): `Vehicle.find(tree)`, grup `vehicle`; `destinations()`, `fuel_cost(id)`, `can_travel(id)`, `travel_to(id) -> bool`, `can_return()`, `return_home() -> bool`, `is_repaired()`, `at_home()`, `location` (&"" = yerleşim), `selected_destination()`, `select_next()`, `start_repair()`. Tüm denge değerleri `@export`.

### Kayıt
- `vehicle` → `{state, location, dest, work_done?}`. Onarım ilerlemesi geri gelir (tekrar yüklemede iş çoğalmaz); hazır aracın yeri geri gelir ve bayrak tutarlı kılınır; bayrak varken "hurda" kaydı aracı bozmaz. Oyuncunun konumunu oyuncu kendisi yükler.
- Yeni engeller mevcut `obstacle:<id>` sözleşmesiyle (`hastane_kapi`, `sanayi_barikat`, `yeralti_kapi`, `sehir_barikat`, `siginak_kapi`). Yeni depolar `cache:`, noktalar `pickup:<bölge>_<tür>_<n>`, karşılaşmalar `encounter:`.

## Nasıl test edildi
- `tests/test_dunya2.gd`: 5 bölgenin verisi (tehlike değerleri, çarpan, öne çıkan kaynakların bölgede bulunması, ipucu), sahneleri (kilitli, arka plan stili ve çizimi, ≥6 kaynak, depo, ≥2 karşılaşma ve benzersiz kimlik, hayatta kalan, DocSpot1/StorySpot1, engelin sınırda olması ve bayrağı); eski bölgelere eklenen işaretler; Kemal/Leyla/Selim/Erdem (rol, etkileşim); bayrak şartlı engel (bayraksız: ipucu, maliyet alınmaz, iş yok; bayrakla: maliyet + iş, temizlenince bölge açılır), anahtar kartla anında açılma (`obstacle_cleared` bir kez), Hastane kapısında mühendis rolü, kayıttan açık dönme; araç onarımı (BUILD + mühendis, metal/yakıt harcanır, iptalde iade, bayrak, görünürlük, dışarıdan bayrak); yolculuk (hedef listesi ve sırası, yakıtsız/kilitli/gece yok, gece prompt'u, seçim döngüsü, teknoloji çarpanı, oyuncu girişte, yakıt, sinyal, dönüş noktası, ikinci yolculuk yok, gece dönüş, yakıtsız dönüş yok); kayıt (JSON üzerinden); test haritası (hurda Askerî'de, başta yalnız Kasaba hedef, yakıt uzaklıkla artar, araç ve tabela inşa noktalarından ≥40 px uzak, 5 bölge kilitli, 5 engel sınırda, özel karakterler bir kez, Hastane kapısı Orman'ın sol sınırında). Kontrollerin çalıştığı iki beklenti bozularak doğrulandı.
- Geçici betikle (commit'lenmedi) gerçek haritada: bölgeler açılıp araçla Hastane, Son Sığınak ve Yer Altı'na gidip dönüldü; oyuncu zeminde kaldı (y = 0), bölge etkinleşti ve `current_region` doğru, dönüşte Başlangıç.
- `test_dunya`, `test_kesif`, `test_kayit` ve diğerleri geçmeye devam ediyor. **Cihazda denenmedi.**

## Bilinen eksikler
- Görseller yer tutucu (`Polygon2D`); kilitli engelde ayrı "kilit" görseli yok, ipucu yalnız etkileşim metninde.
- Hedef seçimi geçici: araç ve tabela ayrı yerde (yerleşimde araçla aynı yere ikinci bir etkileşim sığmıyor; oyuncu en yakını seçtiği için noktalar ayrık olmalı). R'nin seçim ekranı gelince tabela kaldırılabilir.
- Yakıt yetmezse araç varış noktasında kalır; oyuncu yürüyerek döner, yakıt bulunca dönüş noktasından araçla gelebilir. Yerleşimde araç gizli kalır (ayrı bir "araç uzakta" göstergesi yok).
- İşçiler/mühendis Askerî'deki hurdaya ve Hastane kapısına yürür (diğer engellerdeki gibi uzun yol); bu sırada karşılaşmalar yalnız oyuncuyu hedeflediği için güvendeler (KARARLAR 22).
- Belge toplanabilirleri (M'nin `document_pickup`) ve görev bağlantıları konmadı (Q'nun işi); yalnız işaretler var.
- Denge değerleri (maliyetler, iş, çarpanlar, yakıt) tahmin (GDD 21).

## Karar, onay bekliyor
1. **Dönüş gece de serbest** (`return_needs_day = false`): gece bastırınca oyuncu araçla kaçabilsin. Gidiş yalnız gündüz.
2. **Araç yeri x = -300** (sol duvar ile Depo arası; görev tanımındaki "x ≈ 450 ama duvarın içi" çelişkisinde içeriyi seçtim; sağ tarafta Hastane binası ile duvar arasında yer yok). Hedef tabelası x = 15.
3. **Hedef seçimi iki noktayla** (araç = "Sür", tabela = "Hedef ›"): tek noktada hem döngü hem onay dokunmatikte yapılamıyor.
4. **Yer Altı ve Son Sığınak kapıları maliyetsiz ve işsiz** (kart/telsiz kodu yeter, anında açılır); Sanayi ve Şehir barikatları bayrak + kaynak + işçi CLEAR işi.
5. **Hastane kapısı** 12 metal + 35 iş (mühendis), ayrıca bayrak yok.
6. **Yakıt formülü** 1500 px başına 1 yakıt (tek yön), onarım 20 metal + 6 yakıt, 60 iş.
7. **Kemal, eski `askeri_muhendis` kimliğinin yerine geçti:** eski kayıtta mühendisi kurtarmış oyuncuda Kemal tekrar kurtarılabilir görünür (kimlik değişti). Aşama 6 öncesi kayıtlar için önemsiz sayıldı.
8. **Selim ve Erdem `StorySurvivor` (kurtarılamaz)**; Erdem'in rolü `soldier` olarak işaretli (Q gerekirse değiştirir). Leyla ve Kemal kurtarılabilir (`interact_enabled = true`).
9. Hikâye işaretleri her bölgede `StoryMarkers` kapsayıcısında (MIMARI'deki kapsayıcı listesine eklenmesi önerilir).
10. `story_survivor.gd` H'nin örneğindeki gibi `scenes/world/regions/` altında (P'nin `scripts/` klasörlerinde bölge betiği yeri yok).

## Çekirdek değişiklik istekleri
- `SaveManager.LOAD_ORDER`'a `"vehicle"` (şu an sona düşüyor; `story` ve `regions`'tan sonra olması yeterli, şu hâliyle de doğru çalışıyor).
- `docs/MIMARI.md`: grup `vehicle` (P), bölge kapsayıcısı `StoryMarkers`, `RegionObstacle.required_flag/locked_hint/required_role`.
- Zorunlu çekirdek değişiklik yok; `EventBus`'a yeni sinyal eklenmedi (`vehicle_traveled` zaten vardı).

## Diğer bölümlerin bilmesi gerekenler
- **Q:** özel karakterler `Regions/<Bölge>/Survivors/<id>` (`kemal`, `leyla`, `selim`, `erdem`; `StorySurvivor.interact_enabled`). İşaretler `Regions/<Bölge>/StoryMarkers/DocSpotN|StorySpotN`. Bayraklar: `askeri_kayitlari` Sanayi'yi, `anahtar_kart` Yer Altı'nı, `yeralti_kayitlari` Şehir Merkezi'ni, `erdem_telsizi` Son Sığınak'ı açılabilir yapar (engel yine oyuncu etkileşimiyle açılır). `arac_onarildi` P koyar; Q görev için dinleyebilir ya da koyarak aracı onarabilir.
- **R:** `Vehicle` API'si yukarıda; seçim ekranı `destinations()` + `fuel_cost()` + `travel_to()` kullanabilir, sonra `Selector` noktası kaldırılabilir. Prompt'lar `VehiclePoint.get_prompt()`.
- **M:** görev hedefi "bölgeye ulaş" için `EventBus.region_entered`, araçla varışta da yayılır (RegionManager); `vehicle_traveled(region_id)` ayrıca dinlenebilir.
- **N:** `vehicle_fuel_cost` çarpanı okunuyor (küçük = ucuz).
- **O:** yeni bölgelerde karşılaşma noktaları `Encounters` altında (`hastane_1..3`, `sanayi_1..3`, `yeralti_1..3`, `sehir_1..4`, `siginak_1..2`); tehlike 2-5.
- **K/R:** `RegionData` alanları 5 yeni bölge için dolu (`unlock_hint` dahil).

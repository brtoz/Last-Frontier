# Mimari ve Sözleşmeler

## Dünya
- Ana sahne: `scenes/world/test_map.tscn`. Zemin üst yüzeyi **y = 0**; her şey y = 0 üzerinde durur (yukarısı negatif y).
- Harita x = -10500 ile +14500 arası (Aşama 6); yerleşim merkezi x = 0. Gece zombileri yerleşim sınırının `WaveConfig.spawn_distance` (500) px ötesinde doğar (`WaveManager.spawn_position(yan)`).

## Yerleşim sınırı ve halkalar (Aşama 1a)
- **Tek sınır tanımı:** `SettlementBounds` (`scripts/world/settlement_bounds.gd`): `edges(tree) -> Vector2(sol, sağ)`, `edge_x(tree, yan)`, `contains(tree, x, pay)`. Bir yanın sınırı: kurulu en dış duvar; yoksa açılmış en yakın duvar noktası; o da yoksa Karargâh ± `SettlementConfig.bounds_fallback`. Kullananlar: asker hattı (`UnitManager.wall_inner_x`), birliklerin "duvar dışı" hesabı (`Unit._is_outside`, pay `UnitStats.outside_margin`), çanta (`PlayerBag.is_in_settlement`), dalganın doğum yeri, `tools/sim/sim_denge.gd`. Yeni kod duvarın içini/dışını kendisi hesaplamaz.
- **Noktalar (`BuildSites`), soldan sağa:** WallLeft -922 · İlaç Deposu · Metal Atölyesi · Araştırma Masası · [araç -590, batı kampı -502] · **WallNearLeft -450** · Tower · Depo · Çiftlik · Odun Atölyesi · Karargâh 78 · Kışla · Mühendislik · TowerRight · **WallNearRight 486** · [hurda yığını 526, doğu kampı 590] · Mühimmat · Hastane · Jeneratör · Onarım · WallRight 1076. Çizimler birbirine binmez (`tests/test_acilis.gd`).
- **Açılma (`test_map.gd`):** Karargâh → yakın duvarlar, iki kule, iki yan bina. Bir yanda ilk bina kurulunca o yanda aynı anda `OPEN_PER_SIDE` (2) kilitsiz nokta açık durur (inşaatı süren de sayılır). Kilitli nokta (`BuildSite.is_gated()`: bayrak, ön şart binası ya da araştırma eksik) sayılmaz ve arkasını bekletmez. İki yakın duvar kurulunca dış duvarlar (`WallLeft`/`WallRight`, eski kayıttaki adlar) açılır; dışarıdaki bina noktaları o yandaki dış duvar kurulunca aynı sıraya eklenir. Açılan nokta kapanmaz; bu yüzden kilidi sonradan kalkan noktayla bir yanda kısa süre üç kilitsiz nokta durabilir (KARARLAR 97; Mühendislik Atölyesi bitince sağda) (`tests/test_zincir.gd`).
- **Nokta simgesi (`BuildSiteVisual`):** `badge()`: `&"lock"` (kilitli; nokta ayrıca `locked_alpha` ile soluk), rol adı (yalnız o rol kurar) ya da `&""`. `refresh_badge()` belli aralıkla çağrılır. Simge birliklerin arkasında çizilir. İlerleme çubuğu ve bekleme simgesi çizimin dolu alanının (`VisualKit.blank_top()`) hemen üstündedir: inşaatta o anki iskele karesi, yükseltmede kurulu bina.
- **Sıkışık askerler (`CrowdSpread`, `scripts/visual/crowd_spread.gd`):** duran askerlerin yalnız çizimi 13 px arayla ve iki derinlikte dağıtılır; kayma `MAX_SHIFT` (28 px) sınırını aşmaz, aynı noktada üçten çok asker yığılınca (Karargâh'ta yatan yaralılar) sonrakiler yine üst üste biner; `CharacterAnimator` uygular. Gerçek konum, menzil ve hedef seçimi `global_position`'dan okunur, bu kaymayı bilmez. Çizimin yeri gereken efektler (namlu ışığı, iz) `VisualComponent` konumunu kullanır.
- **Kazık (`Wall`, `scenes/buildings/wall.tscn`):** sayılar `data/settlement/wall_stakes.tres` (`WallStakesConfig`). `can_stake()`, `stake_cost()`, `order_stakes()`, `stake_rows()`, `Wall.max_rows()`; sıra saatleri `WallStakesConfig.rows_for(gün)` (ilk gün `first_day_row_from_sec`, öğleden sonra); kayıtta `stake_hits` ve `stake_day` (binanın `building` alanı). İstem ve bedel `BuildSite.stake_wall()` üzerinden çıkar: karşılanabilen yükseltme ve ana görevin istediği yükseltme (`QuestManager.wants_upgrade(id)`) önce gelir.

## Bölgeler (Aşama 5)
`Regions` altında soldan sağa: Orman [-4000, -1000) kilitli · Başlangıç [-1000, 1000) · Kasaba [1000, 4000) · Askerî [4000, 6500) kilitli.
- Her bölge `scenes/world/regions/<id>.tscn`, kökü `Region` (`scripts/world/region.gd`): `id`, `display_name`, `width`, `unlocked_by_default`, `is_unlocked`. Konum = sol kenar.
- İçerik kapsayıcıları: `Background` (parallax/arka plan), `Pickups`, `Survivors`, `Obstacles`, `Caches` (terk edilmiş depolar), `Encounters` (L: gündüz zombi grupları). `EncounterPoint.gentle_first`: nokta ilk temizliğe kadar `EncounterConfig.gentle_first_size` zombiyle gelir, sonra olağan boya döner (Kasaba, Orman ve Askerî bölgenin bütün noktaları, Hastane'nin ve Sanayi'nin ilk iki noktası); `ever_cleared` kayda yazılır, eski kayıtta yoksa temizlenmemiş sayılır.
- `RegionManager` (autoload): `regions()`, `get_region(id)`, `region_at(x)`, `is_unlocked(id)`, `unlock(id)`, `current_region`. Oyuncuya 1200 px'ten uzak bölgeler (yerleşimi içeren hariç) devre dışı ve gizli olur: içindeki çarpışmalar da fizikten çıkar. Bu yüzden yerleşime ait genel düğümler (birlikler, zombiler, binalar) bölgelerin içine konmaz.
- Kilitli bölgeye geçiş, sınırdaki **engel** ile kesilir: katman 7 (obstacles) `StaticBody2D`. Oyuncu ve birlikler bu katmanla çarpışır, zombiler çarpışmaz. Engel temizlenince `RegionManager.unlock(id)` ve `EventBus.obstacle_cleared`.

## Bölgeler (Aşama 6)
Soldan sağa: Yer Altı Tesisi [-10500, -7500) · Hastane [-7500, -4000) · Orman · Başlangıç · Kasaba · Askerî · Sanayi [6500, 9500) · Şehir Merkezi [9500, 12500) · Son Sığınak [12500, 14500). Yeni beşi kilitli başlar; iskeletler koordinatörün, içerik P'nin.
Açılma şartları (P, `RegionObstacle`'a bayrak şartı ekler): Hastane: yol kapısı (mühendis CLEAR işi + kaynak) · Sanayi: `askeri_kayitlari` bayrağı + kaynak/iş · Yer Altı: `anahtar_kart` · Şehir Merkezi: `yeralti_kayitlari` · Son Sığınak: `erdem_telsizi`.

## Hikâye sözleşmesi (Aşama 6)
- `StoryState` (autoload): `chapter` (1-10, `set_chapter`), `set_flag/has_flag/has_all/clear_flag`, `set_choice/get_choice/has_choice`. Sinyaller: `story_flag_set`, `story_chapter_changed`, `story_choice_made`. Kayıt kimliği `story`.
- Ortak bayraklar (bölümler bunlara bağlanır; yenisini ekleyen raporda yazar):
  - Bölge: `askeri_kayitlari`, `anahtar_kart`, `yeralti_kayitlari`, `erdem_telsizi`.
  - Araç: `arac_onarildi` (P koyar).
  - Karakter: `leyla_katildi` (Q koyar, Dr. Leyla kurtarılınca; N'nin İlaç Üretimi araştırması ister).
  - Zombi: `denek0_gecesi` (Q koyar → O sonraki gece Denek 0'ı gönderir), `denek0_olduruldu` (O koyar); `final_gecesi` (Q koyar → O en büyük dalgayı gönderir), `final_gecesi_tamam` (O koyar, o gece temizlenince).
  - Hikâye (Q, StoryDirector): `bolumN_tamam`, `bolum7_karar`, `bolum10_karar`, `karar1_yardim`/`karar1_zorla`, `selim_muttefik`, `sanayi_saldirisi`, `karar2_yayin`/`karar2_teslim`, `final_ulasildi`, `kemal_oldu`/`leyla_oldu`; StoryPoint bayrakları Q raporunda.
  - Kararlar: `choice_1` = `help` | `force`, `choice_2` = `broadcast` | `surrender`.
- Final: Q `EventBus.story_ending_reached(ending_id, title, epilogue)` yayar (`yeni_safak` | `kapali_kapilar`); R final ekranını gösterir.
- Diyalog: `DialogueData` (`id`, `lines: [{speaker, text}]`, `choices`, `pauses_game`). Gösterme isteği `EventBus.dialogue_requested.emit(d)`, bitiş `EventBus.dialogue_finished(id, choice)` (seçenek yoksa -1). Kutuyu R yazar; arayüz yokken diyalog oyunu durdurmaz. Yalnız `pauses_game` diyaloğu (`DialogueBox.is_blocking()`) kontrolleri gizler ve bütün dokunuşları alır; diğerleri küçük kutuda durur, kutuya dokununca ya da süresi dolunca ilerler.
- Görevler (M): `QuestManager` (grup `quest_manager`): `start(id)`, `is_active(id)`, `is_completed(id)`, `active_quests()`, `progress(id)`. Sinyaller `quest_started/progressed/completed/failed`, belge için `document_found`. Görev verisi `data/quests/`, diyalog verisi `data/dialogues/`.

## Sade HUD (Aşama 2, KARARLAR 94)
- `Hud` (`scripts/ui/hud.gd`): sürekli yedi gösterge (lider canı ve mermisi, nüfus, odun, metal, yiyecek, tek satır görev). `indicators()` o an ekranda duran kalıcı göstergeleri verir; ilk üç gün 7'yi geçmez (`tests/test_sade_hud.gd`). Yeni bir gösterge buraya da eklenir. Kendi sinyali olmayan değişiklikleri (geceye eklenen baskın, saate bağlı görev metni) `POLL_SEC` arayla yoklar. Liderin mermisi silah (`icon_leader_gun.png`), silah bedeli olan stok mermi simgesiyledir; `HudUnlocks.AMMO_LOW`'un altına inince bir kez bildirim çıkar (`_check_ammo_low()`). Moral HUD'da yoktur, yönetim ekranındadır; yalnız kademesi düşünce bildirilir. Liderin canı `health_low_ratio`'nun altına inince de bir kez çıkar, can dolunca yeniden kurulur. Büyük dalga duyurusu (`horde`) sayılır; gün numarası ve onun yerinde duran gece sayacı (`zombies_left_text()`) geçici olduğu için sayılmaz.
- `HudUnlocks` (`Hud.unlocks`, `scripts/ui/hud_unlocks.gd`, kayıt kimliği `hud`): `ammo`, `medicine`, `fuel`, `weather`. `unlock(anahtar)` bu kayıt için açar ve geri alınmaz; `scan()` durumdan kendisi açar (ilgili bina, `BUILDINGS`: Mühimmat Atölyesi, Hastane ya da İlaç Deposu, Jeneratör; binadan önce o kaynağı isteyen işi başlatan hikâye bayrağı, `FLAGS`; mermi `AMMO_LOW`'un altına inince; açık olmayan hava ya da tahmin). Yeni bir iş ilaç, yakıt ya da mermi isterse göstergesi ondan önce açılmış olmalıdır. `is_shown()` ayrıca `from_day` (4) gününü, hava bir gün fazlasını bekler (`LATER_DAYS`). Göstergeyi anlatan ipucu da onu bekler (`HintOverlay`). Kayıtta `hud` yoksa (1.2.0 ve öncesi) hepsi açık sayılır.
- Gün numarası `Hud.show_day()` ile gün doğunca `day_show_sec` saniye belirir (`is_day_shown()`). Saat, evre, bölge ve hava `ManagementMenu` → Birlikler → Yerleşim'dedir (`time_line()`, `weather_line()`, `horde_line()`); stok, kapasite ve günlük gelir aynı sekmenin "Kaynaklar" satırlarında (`resource_line()`, `resource_shown()`: HUD'da açılmamış mermi, ilaç, yakıt burada da yok).
- **Yönetim ekranı dört sekmedir (KARARLAR 110):** `ManagementMenu.TABS` = `TAB_UNITS` (Birlikler: roller, Kaynaklar, Yerleşim, Üretim `production_lines()`, Bulunan ekipman), `TAB_QUESTS` (`QuestPage`; yan görevlerin altında Bölgeler `region_lines()`), `TAB_RESEARCH` (`ResearchPage`), `TAB_SETTINGS` (Kaydet, Yükle, Kaydet ve Ana Menü, `SettingsForm`). "Kapat" sekme satırındadır. `EventBus.research_menu_requested` menüyü Araştırma sekmesinde açar (`open_tab(id)`). `SettingsForm` (`scripts/ui/menu/settings_form.gd`) ayar denetimleridir; ana menünün `SettingsScreen`'i de onu kullanır. Duraklatma menüsünü yalnız `App` (geri tuşu, uygulamanın arkaya geçmesi) açar.
- `Hud.notify()` yalnız kayıp, görev ve oyuncunun yapabileceği bir iş için çağrılır. Bilgi veren olay (yiyecek dağıtımı, çanta teslimi, ganimet, iyileşme, ekipman, hava, temizlenen sürü) yazı çıkarmaz.
- `PlayerGauges` (çanta ve dayanıklılık) çanta boş, dayanıklılık tamken gizlidir (`is_shown()`).

## Teknoloji ve gelişim sözleşmesi (Aşama 6)
- `TechManager` (autoload): `modifier(key) -> float` (varsayılan 1.0), `add(key, mult)` (çarparak), `set_modifier`, `clear()`. Sinyal `tech_modifier_changed`. Kayıt N'nin araştırma düğümünde; yüklenince etkileri yeniden kurar.
- Anahtarlar (okuyan sistem değeriyle çarpar): `wall_thorns` (1'in üstü: duvara vuran zombiye `Building.thorn_damage` × (çarpan − 1) hasar döner), `wall_health`, `tower_range`, `building_health`, `build_speed`, `repair_speed`, `production_speed`, `storage_capacity`, `heal_rate`, `medicine_per_treatment`, `soldier_damage`, `soldier_fire_rate`, `vehicle_fuel_cost`. N bu anahtarları ilgili sistemlerde okutur.
- Bina seviyesi (N): `Building.level` (1'den başlar), `BuildingData.levels: Array[BuildingLevel]` (`levels[0]` = 2. seviye); yükseltme kaynak + iş ister, `EventBus.building_upgraded(building, level)`. `BuildingData.health_modifier_key` (varsayılan `building_health`; duvar `wall_health`) canı ölçekler, oran korunur. `BuildingData.required_research`: o araştırma bitmeden inşa edilemez.
- Araştırma (N): `ResearchManager` (grup `research_manager`, kayıt kimliği `research`): `start/cancel/is_done/available/status/block_reason`; iş türü `Job.Type.RESEARCH`, masa grubu `research_desks`. Veri `data/research/` (`ResearchData.required_flags`, ön koşullar, maliyet, süre). Sinyaller `research_started/completed`. Kısa etki `ResearchData.short_effect` (balon kartında tek satır). Sahadan seçim (KARARLAR 110): `choices()` en çok üç öneri verir (önce `guide_order`, sonra ağaç sırası; güne ve kaynağa bakmaz; araştırma sürerken boş), `pick(id)` seçer, `desk_choice()` masada ödenecek araştırmadır (seçilen, yoksa kaynağı yeten ilk öneri, yoksa ilki). Yönlendirme (KARARLAR 106): `suggested()` `ResearchTree.guide_order`'daki ilk açık araştırmayı verir (masa kurulu, başka araştırma sürmüyor, kaynak yetiyor, gün `guide_from_day` ve sonrası; yoksa null). Kurulu masanın inşa noktası `desk_choice()`'i basılı tutup ödenen iş olarak sunar (`BuildSite.desk_research()`); `NightPrep.step()` yalnız `suggested()` varken, duvar onarımından hemen sonra gösterir (`research` adımı).

## Araç ve hikâye işaretleri (Aşama 6, P)
- `Vehicle` (grup `vehicle`, kayıt kimliği `vehicle`): `start_repair`, `destinations()`, `fuel_cost(id)`, `can_travel/travel_to(id)`, `can_return/return_home()`. Onarılınca `arac_onarildi` bayrağı; yolculukta `EventBus.vehicle_traveled(region_id)`. Yakıt: her 1500 px için 1 (`vehicle_fuel_cost` ile çarpılır). Lider düşüp kalkınca (`player_revived`) uzaktaki araç yakıtsız yerleşime döner.
- Hikâye karakterleri bölge sahnelerinde `StoryMarkers` altında (`scenes/world/regions/story_survivor.gd`).
- `RegionObstacle` ek alanları: `required_flag` (bayrak yoksa kilitli), `locked_hint` (kilitliyken gösterilen ipucu), `required_role` (işi yalnızca bu roldeki birlik yapar).

## Depo ve tüketim (Aşama 5)
- `ResourceManager.set_capacity(type, n)` / `get_capacity(type)` (-1 sınırsız) / `free_space(type)`. `add()` kapasiteyi aşmaz. Sinyal: `resource_capacity_changed(type, capacity)`. Toplanan kaynağa bir yük daha sığmayınca `Hud` bir kez "Depo doldu" der; stok %80'in altına inmeden yinelemez.
- Üretim binaları (atölyeler dahil) ürünü parti bitince stoğa koyar. `Workshop.pending` yalnız Aşama 1b öncesi kayıtların bekleyen ürünüdür.
- Yiyecek (KARARLAR #19): I, gün doğumunda kişi başı 1 yiyecek harcar ve `food_distributed(fed, hungry)` yayar. J, `hungry` kadar birliği o gün "aç" yapar (yavaş çalışma, düşük hasar).
- Mühimmat (KARARLAR 108): savaşta harcanmaz, askerin mermisi bitmez. Yalnız bedeldir: silah askısı, silah araştırmaları, Mühimmat Atölyesi'nin seviyeleri. `SoldierBonusBuilding` (Kışla, `AmmoWorkshop`) ayakta durdukça `soldier_damage`'ı `BuildingData.effect_at(level)` kadar artırır; farklı binalar çarpılır. `BuildingData.daily_yield` her gün doğumunda bedelsiz eklenir (Mühimmat Atölyesi: bir silahlık mermi).

## İş türleri (Aşama 5)
`Job.Type`: `BUILD`, `REPAIR`, `GATHER`, `CLEAR` (bölge engeli), `PRODUCE` (üretim binası; `work_required = INF`, hiç bitmez, bina `job.progressed` ile üretir). `RESEARCH` (Aşama 6, Araştırma Masası; N). `job.required_role` boş değilse yalnız o roldeki birlik alır (gelişmiş binalar: `Const.ROLE_ENGINEER`). `JobBoard.claim_nearest` bu şartı uygular. `job.keep_worker` (uzaktaki ödenmiş engel, `RegionObstacle.keep_worker`: Sanayi ve Şehir barikatı): alan işçi yolda daha öncelikli işe dönmez; gece düşen iş sabah, köylüler onarımlara dağılmadan bir köylüye verilir (KARARLAR 107).
- **Gelir işleri** `PRODUCE` ve `GATHER` aynı önceliktedir; aciliyetleri ortak ölçektedir (`ResourceManager.need_ratio(tür)`: stok kapasiteye göre ne kadar düşükse o kadar yüksek, yapılamıyorsa -1). Yeni gelir işi `job.urgency` ve `job.product` verir; aynı kaynağa çalışan her işçi o kaynağın öbür işlerini geri iter (`JobBoard.PRODUCT_CROWD`). İşçi elindeki işi başkasıyla `JobBoard.value_of(iş, işçi, konum)` ile kıyaslar; ham `Job.score()` ile kıyaslamak bırak/al döngüsü yaratır.
- **Toplama (Aşama 1a):** `ResourcePickup` odun, metal ve yiyecekte (`data/economy/gather.tres`, `GatherConfig`) bitmeyen bir GATHER işi ilan eder. Köylü yükü alınca işi bırakır (`Unit.cargo_type/cargo_amount`, `set_cargo`), Karargâh'a (`SettlementBounds.hq_x`) taşır; depoya sığmayan kısım yığınına döner. Sınırın en çok `max_outside` dışına çıkılır; başka bölgeler, akşam dışarısı ve yakınında zombi olan yığın alınmaz. Yığın her sabah tam miktarının `refill_ratio` katı, köylülerin menzilindeyse (`is_in_reach()`) gün içinde de her `regrow_sec` saniyede `regrow_ratio` katı kadar dolar; ikisi de nüfusla büyür (`GatherConfig.refill_factor`). API: `units_left()`, `take(n)`, `put_back(n)`, `refill()`; `renews = false` ikisini de kapatır (karşılaşma ödülü).
- **Kısa gece (Aşama 1a):** dalganın son zombisi ölünce `WaveManager` `DayNightManager.end_night_early(WaveConfig.early_dawn_sec)` çağırır; saat hızla şafağa gelir ve gün doğar. Final (`is_final`) ve Denek 0 (`denek0_in_wave`) gecelerinde çağrılmaz; `add_extra` şafağı geri alır (`cancel_early_dawn`). İlk gece dalga tek yandan gelir (`two_sided_from_day`) ve duvara `first_night_climb_sec` dayanan zombi üstünden aşar (`Zombie.climb_delay_override`). Oyuncu doğum yerinin yakınındaysa zombi `spawn_view_clearance` kadar ötesinde doğar.
- **Yön oku:** `Hud.wave_arrows` (`WaveArrows`, `scripts/ui/wave_arrows.gd`): akşam `side_warning_sec` kala ve gece ekran dışında zombi varken kenarda kırmızı ok. Ekipman gerekmez; Telsiz Yükselticisi oku sabahtan gösterir ve zombi sayısını yazar. Duvar alarmı: `EventBus.building_attacked(bina)` ekran dışındaki bir duvardan gelirse, o yanda ekran dışında zombi olmasa da, ok yanıp söner (`is_alarmed(yan)`, sinyal `wall_alarm(yan)`). `drawn_sides()` ekranda çizili duran yanlardır.
- **Büyük dalga (Aşama 2, KARARLAR 95):** takvim ve çarpanlar `WaveConfig`'te (`big_wave_first_day`, `big_wave_every`, `big_wave_mult`, `big_wave_max_count`, `after_big_mult`; `is_big_day(gün)`). Final gecesinin karışımı ayrıdır (`final_count`, `final_composition(gün)`, `final_group_count(gün)`): `final_early_day`'e kadar `final_early_*`, `final_late_day`'den sonra `final_*`, arada adım adım; Brute oranı hep `final_brute_ratio` (kullanıcı kararı, KARARLAR 67). Finalde iki yan birlikte dolar, Brute'lar grubun önünde doğar (KARARLAR 107). Dalganın başından gecenin `final_charge_fraction`'ı kadar süre geçince `WaveManager.final_charge_due()` kalan zombileri hücuma kaldırır (`Zombie.charging`): menzilli tür yolunu kesmeyen binanın önünde durmaz (KARARLAR 106). `night_count(sayı, gün, sıradan)` yerleşime göre ölçeklenmiş dalgaya en son uygulanır; `build_plan` ve `wave_side_counts` aynı işlevi kullanır. Final dalgasına uygulanmaz. Denek 0'ın gecesi ve ertesi takvimde büyük de olsa sıradan boyda gelir: `WaveManager.is_plain_night(gün)` (KARARLAR 103); plan, ok sayısı ve bütün duyurular buna bakar. `is_big_tonight()` (takvim ya da final), `is_big_tomorrow()`, `tomorrow_count()`, `remaining_count()`. Büyük günün ertesi, büyük dalga gelmemiş olsa da hafiftir. Bayrak gece başladıktan sonra konursa Denek 0'ın gecesi yarındır: yarının duyurusu hemen buna göre değişir, `tomorrow_count()` onu da sayar (KARARLAR 104). Kayıt `wave_manager`: `denek0_day` (Denek 0'ın dalgaya katıldığı son gece, 0: hiç) ve `wave_day` (son başlayan dalganın gecesi: gece kaydında dalga Denek 0'sız başladıysa öyle yeniden kurulur); eski kayıtta yoksa takvim ve bayrak geçerlidir. Gece kaydında dalga hikâye bayraklarından önce kurulduğu için `load_save_data` onu yeniden kurar.
- **Gece sayacı ve duyuru:** `Hud.refresh_horde()`: gece `zombies_left_text()`, gündüz alt satırın sonunda "Yarın" ya da "Bu gece" ile kafatası, `horde_warning()` (`tomorrow` / `tonight` / boş) ve Telsiz Yükselticisi varsa `horde_count_text()`. Simgeler `icon_zombie.png`, `icon_horde.png` (`assets/ui/src/gen_b1_icons.py`).
- **Sis ve menzilli zombi:** Spitter'ın menzili ve bina önünde durduğu uzaklık `zombie_range` çarpanıyla kısalır (`Zombie.ranged_range()`). Sis `soldier_range`'i `zombie_range`'den çok kısaltırsa Spitter askerlerin erişemeyeceği yerden tükürür ve gece bitmez (`tests/test_buyuk_dalga.gd`).
- **Görev oku (Aşama 1b):** `Hud.quest_arrow` (`QuestArrow`, `scripts/ui/quest_arrow.gd`): görev satırındaki görevin hedefi ekran dışındaysa kenarda, dalga oklarının altında küçük lamba sarısı ok. Gece ve hedef ekrandayken söner (`side()`: -1, 0, 1).
- **Asker dağılımı:** kule yalnız sınırın dışını vurabiliyorsa savunma noktasıdır (`UnitManager._tower_covers`); dış duvar kurulunca askerler dış duvara gider.
- **Görev kancaları:** `QuestManager.wants_survivor(id)` (görevin istediği kişi nüfus sınırını aşar), `main_targets()` (ana görevin gösterdiği bütün nesneler, liderin seçim önceliği), `main_build_sites()` (bunların inşa noktaları: boş nokta ve güçlendirilecek kurulu duvar; yaralı lidere Karargâh; hedef işareti, `BuildSiteVisual`), `target_x(görev, x)` (etkin hedefin `x`'e en yakın yeri, yeri yoksa NAN). Yer hesabı `QuestTarget`'tadır (`scripts/quests/quest_target.gd`): yapımı ödenmiş nokta hedef sayılmaz; bölge açma hedefinde engelin bedeli ödenmişse (`is_being_cleared()`) `target_x` Karargâh'ı, görev satırı gündüz `TEXT_CLEARING` metnini, gece beklemeyi verir (yerleşimde yapılacak sıradaki hazırlık varsa ok onu gösterir, `home_x()`); hedef bina zincirde gizliyse onu açacak nokta döner. Yeni hedef türü ya da yeri olan yeni bir bayrak oraya eklenir. Hedef türü `role` (birlik rolü sayısı); `survive_nights` hedefinde `target = "total"` oyun başından beri geçen geceleri sayar. `QuestObjective.day_description` doluysa gündüz `description` yerine o gösterilir (`current_description()`); ilk gece hedefinin gündüzünde metni ve okun yerini `NightPrep` (`scripts/quests/night_prep.gd`) yapılan işe ve kaynağa göre verir; dört asker hedefinde aynı işi `SoldierPrep` yapar. `NightPrep` aynı işi beşinci gece hedefinin (`besinci_gece`) gündüzünde duvarlar, kamptaki kişi, askı, nüfus doluysa Karargâh yükseltmesi ve duvarlara yapılacak iş kalmadıysa boş bina noktası için, `SoldierPrep` (`scripts/quests/soldier_prep.gd`) "Dört askere ulaş" (`dort_asker`) için yapar: Kışla, kamptaki kişi, silah askısı.
- **Kaynak ödülünün günü (KARARLAR 106):** `QuestData.reward_from_day`'den önce biten görev `reward_resources`'u vermez; bugün geçerli ödül `current_reward()` (görev sayfası da onu gösterir).
- **Uzak görev hedefi (KARARLAR 103):** `DayTrip` (`scripts/quests/day_trip.gd`, `QuestManager` tutar) lider → hedef → Karargâh yolunu `Player.speed` ile süreye çevirir; kalan gündüz yetmiyorsa hedef sabaha kalır (`QuestManager.is_deferred(id)`). O sırada `guide(id)` (HUD satırı bunu kullanır; `progress()` değişmez) lider dışarıdaysa dönmeyi, yerleşimdeyse `NightPrep.step()` sırasını yazar; `target_x`, `main_targets` ve işaret de aynı yeri gösterir. Açılacak engelin bedeli ayrılır (`QuestTarget.reserve()`): hazırlık onu harcatmaz. Yerleşimden malzeme götürülen hedefte (`StoryPoint.bring_from_home`: Selim'in kampı) malzeme eksikse hedef yarına kalmış sayılır, yapılacak hazırlık yoksa satır eksiği yazar (`QuestTarget.missing_goods`, `TEXT_GATHER`; KARARLAR 107); `StoryPoint.heals_leader` (Selim ve kampı) etkileşimde liderin canını doldurur. Bırakılan hedef ertesi sabaha kadar, yaklaşınca verilen izin yerleşime dönene kadar geçerlidir (titremez). Yeri hep yerleşimde olan türler `QuestManager.HOME_TYPES`'tadır. Hedef o gün ilk kez gösterilirken `trip_first_sec` ek pay aranır. Bir güne sığmayan hedefe zamanında çıkan lider gece olana kadar geri çağrılmaz (`Call.FAR`). Yerleşimden uzakta düşen lider o gün yeniden uzağa yollanmaz (`leader_fell`). Hazırlık işi kalmayınca satır akşama kadar yerleşimde kalmayı söyler, ok Karargâh'ı gösterir; akşam (`NightPrep.is_evening()`, dalga okunun saati) satır beklemeyi söyler, ok yakın yandaki duvarı gösterir (KARARLAR 104, 105). Büyük dalganın gününde (5. gün dışında) yerleşimdeki lider uzağa yollanmaz. Yaralı lidere satır önce iyileşmeyi, ok ve `target_x` Karargâh'ı gösterir (`QuestManager.is_healing(id)`, `DayTrip.needs_healing`; `trip_health_ratio`, `trip_health_out_ratio`, `trip_healed_ratio`; hazırlıktan önceki iyileşme `needs_prep_healing`, `prep_health_*`); o sırada `main_targets()` boştur, hedef işareti Karargâh'ın üstünde durur (`main_build_sites()`). Yönlendirme metninin satıra yazılması `Hud.quest_settle_sec` ve `quest_min_sec` kadar bekler; hedef, gün ya da gece değişince beklemez. Sayılar `LeaderConfig.trip_*`. Hazır araç ve gidiş dönüş yakıtı varsa yol kısalır. Kayda yazılmaz.
- **Gece sığınma (Aşama 1a):** gece işçi ve mühendis kurulu Karargâh'a girer (`Unit.State.SHELTERED`, `is_sheltered()`); güvenli Hastane yoksa yaralılar ve boştaki doktor da. İçerideki birlik görünmez ve `HealthComponent.untargetable` ile hedef alınmaz (`Targeting.is_alive` false döner); nüfusta ve kayıtta sayılır. Sabah, tezgâha çağrılınca ya da Karargâh yıkılınca çıkar.
- **Rol kuralları (Aşama 1a):** `UnitManager.role_change_block(from, to)` engelin nedenini verir (`&""` yok, `last_worker`, `barracks`, `building`, `no_unit`, `invalid`); `can_change_role` bunu sorar. Son işçi rol değiştirmez. Yerleşimde asker yokken silah için kurulu Karargâh yeter (`WeaponStand`), sonrakiler Kışla ister. İşçisiz inşaat: `BuildSite.needs_worker()`, simgesi `BuildSiteVisual`.

- Kapsayıcı düğümler: `Player`, `Pickups`, `BuildSites`, `Buildings`, `Units`, `Enemies`, `Systems`, `UI` (CanvasLayer). `TempCamera`, A bölümü kendi kamerasını ekleyince silinir.

## Autoload'lar (çekirdek, koordinatörün)
| Ad | Görev |
|---|---|
| `EventBus` | Ortak sinyaller. Sistemler birbirini bulmak yerine buradan haberleşir. |
| `GameState` | İstatistikler, `restart()`; `building_destroyed` Karargâh içinse oyunu bitirir (`is_game_over`, `game_over`). |
| `ResourceManager` | `add(type, n)`, `can_afford(cost)`, `spend(cost) -> bool`, `get_amount(type)`. Maliyet: `{Const.RES_WOOD: 5}`. |
| `DayNightManager` | `day`, `is_night()`, `phase_progress()`, `clock_hours()`, `skip_phase()`, `time_scale`. |
| `JobBoard` | İş panosu: `post(job)`, `claim_nearest(worker, pos, types)`, `assign(job, worker)` (doğrudan verir), `release(job, worker)` (işçi verilmezse herkes bırakır), `open_jobs()` (işçi yeri olan işler). |
| `RegionManager` | Bölgeler (yukarıda). |
| `SaveManager` | Kayıt/yükleme (F). Yuvalar: `SLOT_AUTO` (`save.json`), `SLOT_MANUAL` (`save_manual.json`, yalnız "Kaydet" düğmesi), `SLOT_MORNING` (`save_morning.json`, her gün doğumu). `save_game(yuva)`, `load_game(yuva)`, `has_save(yuva)`; yuva verilmezse en yeni kayıt okunur. Yükleme sırasında yayılan `day_started` sabah kaydı yazmaz (`is_loading()`). |
| `StoryState` | Hikâye bayrakları, bölüm, kararlar (Aşama 6). |
| `TechManager` | Teknoloji etki çarpanları (Aşama 6). |
| `Settings` | Oyuncu ayarları (Aşama 7): ses düzeyleri, grafik kalitesi, FPS sınırı; `user://settings.cfg`. |
| `AudioManager` | Ses (Aşama 7): `play_sfx`, `play_ui`, `set_music`, `set_ambience`. Betik U'nun (`scripts/audio/`), kaydı koordinatörün. |
| `App` | Uygulama katmanı (W): ana menü ↔ oyun geçişi, Android geri tuşu ve arka plana alınma. Ana sahne `scenes/ui/menu/main_menu.tscn`, oyun sahnesi `scenes/world/test_map.tscn`. |
| `Perf` | `PerfRuntime` (T): ilk açılışta cihaza göre kalite tahmini, kalite değişince motor ayarları ve `perf_*` grupları. |

## Görsel sözleşmesi (Aşama 7)
- Her görünen varlık sahnesine bir `VisualComponent` (`scripts/components/visual_component.gd`) çocuğu eklenir. `frames` (SpriteFrames) ya da `frames_path` atanır; dosya yoksa mevcut yer tutucu görünür kalır (`placeholder`, varsayılan `../Visual`).
- API: `play(anim)` (yoksa `default_anim`), `face(dir)`, `has_frames()`, `set_frames(f)` (çalışma anında kare dosyası değiştirme; null: yer tutucu geri gelir), `VisualComponent.of(node)`, sinyal `animation_finished(anim)`.
- Animasyon adları (GDD 13.3): oyuncu `idle, walk, run, interact, injured, death`; birlik `idle, walk, work, attack, defend, injured, death`; zombi `idle, walk, run, attack, hit, death`. Bina durumları: `construction, idle, damaged, destroyed` (+ seviye için `idle_2`, `idle_3`).
- Varlık dosyaları (Pixelbolt ile üretilir, KARARLAR 43; tarifler `art/pixelbolt/`): `assets/<kat>/<id>/` altında PNG ve `assets/<kat>/<id>/<id>_frames.tres`. Kat: `characters, units, zombies, buildings, environment, ui, effects`. Kimlikler: `player`; `worker, soldier, doctor, engineer`; `walker, runner, brute, spitter, denek0`; bina kimlikleri `BuildingData.id`; bölge arka planları `environment/<bölge>/layer_<n>.png`.
- Ayak hizası: karenin alt kenarı zemindir; `VisualComponent.offset` ile hizalanır. Ölçüler Art Bible 2.

## Ses sözleşmesi (Aşama 7)
- Kanallar (`default_bus_layout.tres`): Master → Music, SFX, Ambience, UI.
- Ses tablosu `data/audio/sound_bank.tres` (`SoundBank`): `entries` (kimlik → `SoundEntry`: dosyalar, ses düzeyi, ton sapması, eşzamanlı sınır), `music` (durum → kimlik), `ambience` (bölge → kimlik). Dosyalar `assets/audio/<sfx|music|ambience>/`.
- Müzik durumları: `menu, day, night, story, final`. Dosyası olmayan kimlik sessizce yok sayılır.
- Sistemler sesi mümkünse EventBus olaylarından U'nun düzenleyicisi üzerinden alır; olay yoksa doğrudan `AudioManager.play_sfx(&"id", global_position)`.

## Ayarlar (Aşama 7)
- `Settings.set_volume(bus, 0..1)`, `set_quality(Settings.Quality.LOW|MEDIUM|HIGH)`, `set_fps_limit(30|60)`; değişince `EventBus.settings_changed`. Kaliteye bağlı değerlerin tek tablosu `PerfQuality` (`scripts/perf/quality.gd`, T): ışık, gölge, parçacık çarpanı, efekt sınırı, parallax katmanı, düşük çözünürlük çizimi, fizik adımı. `VisualKit` (S) bu tablodan okur. Kodsuz bağlama için `perf_light`, `perf_particles`, `perf_parallax` grupları.

## Yerelleştirme sözleşmesi (Aşama 8)
- Diller: `tr` (kaynak) ve `en`. `Settings.language` (`[general] language`); ilk açılışta Türkçe (`Settings.default_language()`), `Settings.set_language(lang)` anında uygular ve `settings_changed` yayar. `project.godot` → `internationalization/locale/fallback="tr"` (İngilizceye düşmesin).
- Çeviri dosyaları gettext `.po`, anahtar (`msgid`) **Türkçe kaynak metnin kendisi**: `locale/en_ui.po` (Y1: kod/sahne metinleri), `locale/en_content.po` (Y2: `data/` içindeki görünen metinler). `Settings` ikisini de açılışta `TranslationServer`'a ekler; yoksa atlar.
- Görünen her metin `tr()` ile çizilir. Veriden gelen metin (diyalog satırı, konuşan adı, belge, görev, araştırma, bina, bölge, sonsöz) `.tres`'te Türkçe kalır ve **ekrana basılırken** `tr()` ile çevrilir. Sayı/ad içeren metinler kalıp anahtarla: `tr("%s metal eksik") % n`. Kod içinde metni parçalayarak birleştirme yapılmaz.
- Özel adlar çevrilmez: "Son Sınır" (oyun adı ve hikâyedeki yayın), karakter adları (Ece, Kemal, Leyla, Selim, Erdem, Denek 0), SINIR-7. Bölge adları çevrilir.
- Dil değişince kodla yazılmış metinler yenilenmeli: `settings_changed` dinlenir ya da `NOTIFICATION_TRANSLATION_CHANGED` kullanılır.
- Kaynak metin çıkarma: `tools/i18n/` (Y1). `.po` dosyasında `msgstr` boş kalan anahtar Türkçe görünür; testler İngilizce kapsamı denetler.

## Ortak sınıflar
- `Const`: kaynak türleri, grup adları, fizik katmanları (`Const.layer_bit(Const.LAYER_ENEMIES)`).
- `Balance`: ortak denge değerleri (gün/gece süresi, başlangıç kaynakları, oyuncu canı).
- `HealthComponent`: can taşıyan her düğümün **"HealthComponent" adlı** alt düğümü. `take_damage(n, source)`, `died` sinyali. Bulmak için `HealthComponent.of(node)`.
- `Interactable` (Area2D): etkileşim nesnelerinin temeli. Alt sınıf `_on_interact(actor)` ve `can_interact(actor)` yazar, `prompt` metni verir. Yapılamayan etkileşimde sessizce dönmek yerine `deny()` çağırır: `EventBus.interaction_denied(target, reason)` → `ui_deny` sesi ve HUD bildirimi (neden = istem metni).
- `Job`: işçi işi. `add_work(n) -> bool`, `completed` sinyali. Birden çok işçi alabilir: `max_workers` (varsayılan 1; inşaat ve geliştirmede `BuildingData.max_builders` = 3), `workers`, `has_room()`, `has_worker(w)`, `add_worker(w)`, `remove_worker(w)`, `worker_count()`; `worker` ilk işçidir. Yakında (`JobBoard.CROWD_DISTANCE`) boş iş varsa işçiler dağılır.

## Gruplar
| Grup | Kim ekler |
|---|---|
| `player` | A |
| `build_sites`, `buildings` | B |
| `zombies` | C |
| `units`, `unit_manager` | D |
| `regions` | `Region` otomatik |
| `obstacles` | H |
| `interactables` | `Interactable` otomatik |
| `quest_manager` | M |
| `research_manager`, `research_desks` | N |
| `vehicle` | P |
| `story_director` | Q |
| `dialogue_box` | R |
| `night_lights`, `fx_particles`, `fx_remains` | S (görsel) |
| `fx_sprites`, `window_lights`, `flame_sprites` | X2 (efekt sprite'ları, pencere ışıkları, alevler) |
| `perf_light`, `perf_particles`, `perf_parallax` | Kaliteye bağlanacak düğümler (T, `PerfRuntime` uygular) |
| `audio_director` | U |
| `main_menu`, `pause_menu`, `settings_screen` | W |
| `saveable` | Kaydedilecek her şey (bkz. Kayıt sözleşmesi) |

## Fizik katmanları
1 world · 2 player · 3 units · 4 enemies · 5 buildings · 6 interactables · 7 obstacles (oyuncu ve birlik maskesinde)

## Hasar ve hedefleme
- Hasar her zaman `HealthComponent.of(hedef).take_damage(miktar, saldıran)` ile verilir.
- Zombiler `player`, `units`, `buildings` gruplarını hedefler. Askerler ve lider `zombies` grubunu hedefler.
- **Liderin silahı (Aşama 1a, KARARLAR 80):** `PlayerGun` (oyuncunun `Gun` çocuğu, `PlayerGun.of(oyuncu)`), sayılar `data/player/leader.tres` (`LeaderConfig`). Yalnız dururken ateş eder; `Player.target` şu anki hedeftir. `magazine`, `reserve`, `total()`, `set_ammo(şarjör, yedek)`, `fill()`, `is_near_hq()`. Mermi `Const.RES_AMMO` stoğundan düşmez. Kurulu Karargâh'ın (`SettlementBounds.headquarters(tree)`) yanında, son atış ya da yaradan `calm_delay` sonra mermi ve can dolar. Toplam değişince `EventBus.player_ammo_changed(toplam, kapasite)`. Kayıt: oyuncunun `gun` alanı; yoksa dolu başlar.
- Ölen nesne kendi sinyalini EventBus'a yollar (`zombie_died`, `unit_died`, `building_destroyed`, `player_died`) ve kendini siler. Oyuncu silinmez.
- **Karargâh ve lider (Aşama 1b, KARARLAR 82, 87):** Karargâh'ın çarpışması katman 5'tedir; dalga zombisinin `settlement_x`'i Karargâh'tır, dibine gelince vurur. `HealthBar` (`BuildingHealthBar`) hasarlıyken görünür, HUD'daki `HqAlarm` saldırıyı duyurur. Lider düşünce `player_died`, `LeaderConfig.down_sec` sonra Karargâh'ta kalkınca `player_revived(bag_lost)`; Karargâh yoksa `DayNightManager.end_night_early`. Çekilen zombi binalarla çarpışmaz.
- **Tek asker ve içeri giren zombi:** `UnitManager.threatened_side()` uzaklığı o yanın duvarına ölçer ve seçilen yanın dışında zombi kaldıkça değiştirmez. Duvarı aşan her zombiye dövüşmeyen en yakın asker atanır (`Unit.intercept`).

## Asker ve köylü emri (Aşama 1b ve 2, KARARLAR 89, 96)
- `UnitManager.toggle_order(x)` (`x`: liderin yeri; `&"rally"`, `&"hold"`, yakında asker yoksa `&""`), `rally(x)`, `hold_here(x)`, `escorts()`. Sayılar `UnitSetup.rally_radius`, `hold_snap`, `hold_hq_margin`, `max_escorts`; `UnitStats.escort_*`, `follow_speed_mult`.
- `Unit.escort` (peşinde), `Unit.hold_x` (mevzi, yoksa NAN), `has_order()`, `is_holding()`, `clear_orders()`. Değişince `EventBus.unit_orders_changed`. Gece hedef `clamp_inside` ile sınırın içinde kalır.
- `assign_defense`, `solo_side` / `threatened_side` yalnız emirsiz askerlere uygulanır. Hattı menzilinde tutan mevzi o yanın askeri sayılır. Mevzinin yanı `Unit.hold_goal()` ile (gece duvarın içine çekilen yer) bulunur.
- Düğme `TouchControls.order_button` (`OrderButton`). Kayıt: birliğin `escort`, `hold`, `hold_x` alanları (yoksa emirsiz). Görünmesi `UnitManager.can_order()`: asker varsa hep, yoksa Karargâh kurulduktan sonra gündüz.
- **Köylü takibi:** `toggle_order` köylüleri de `call_villagers(x)` ile takar; yalnız köylü varken ikinci basış `&"release"` döner. `Unit.called_left` (kalan sn, `UnitSetup.villager_follow_sec`), `is_called()`, `call_to_leader(sn)`, `end_call()`; liste `UnitManager.called()`, bırakma `release_called()`. `escorts()` yalnız askerleri verir. Köylünün takibi kayda yazılmaz.
- **Bedeli ödenen iş:** iş sahibi, ödeme anında (kayıt yüklemesinde değil) işi ilan ettikten sonra `UnitManager.staff(get_tree(), job)` çağırır; `send_workers(job)` peşindekileri, yoksa en yakın boş köylüyü `Unit.start_job(iş, ordered)` → `JobBoard.assign(iş, işçi)` ile işe koyar. `ordered` işi köylü daha öncelikli iş için bırakmaz. Yeni bedelli iş ekleyen de `staff` çağırmalıdır.

## Bedel ve basılı tutma (Aşama 1b, KARARLAR 88)
- Bedelli `Interactable` alt sınıfı `pay_cost(actor)` ({StringName: int}; kilitliyse boş, kaynak yetmese de dolu) ve `get_title()` (bedelsiz kısa ad) verir. Boş bedel = kısa dokunuş. Sahnedeki String anahtarlı bedel `Interactable.typed_cost()` ile çevrilir. `top_y()` çizimin tepesidir.
- `Player.payment` (`HoldPayment`) `interact` basılıyken ve lider dururken ilerler, sonunda `interact()`'i bir kez çağırır; stoktan yine nesne düşer. Yarım ödeme kayda girmez; basılıyken bedel değişirse ödeme durur, yeni basış ister. Süreler `LeaderConfig.pay_*`.
- `TouchControls` parmağı izler (joystick, düğmeler, uzun sürükleme ve ikinci parmak ödeme sayılmaz). `ContextButton` adı ve `CostSlots`'u nesnenin üstüne, ekranın içine ve HUD'un dışına yerleştirir (`block_rect()`); ilerleme çubuklarının ve görev işaretlerinin (`BuildSite.goal_mark_rect()`) üstüne çıkar. Duraklayınca, uygulama arkaya geçince ve kontroller gizlenince ödeme, emir düğmesi ve `VirtualJoystick` parmağı bırakır.
- Üst şerit: ipucu (`HintOverlay`) ve telsiz altyazısı (`RecordingPlayer`) `Hud.message_band(alan)` / `message_spot(alan, boy)` ile görev satırının sağına yerleşir; `Hud` `hud` grubundadır. Görev satırının ya da bildirimlerin yeri değişince `Hud.band_changed` çıkar, ipucu aynı anda yer değiştirir. Altyazı açılırken ekrandaki ipucunu aynı anda gizler (`HintOverlay.hold()`). Altyazı oyun sürerken dokunuşu almaz ve `ContextButton` onun yerinden kaçınır (`RecordingPlayer.panel_rect()`).
- Nesne seçimi `Player.pick_target`: en yakın nesne; ana görevin istediği boş inşa noktasına `LeaderConfig.quest_target_bonus` px öncelik; öbür görev hedefleri aynı önceliği yalnız bunun yarısı kadar yakınken alır. Gece `fight_radius` içinde zombi varken ya da yükseltme kilitliyken kurulu bina seçilmez; zombi yakınken yığın da seçilmez ve ateş dışındaki ipuçları gizlenir (`Player.is_in_night_fight()`). `BuildSite.missing_builder()`: binanın istediği özel rol yerleşimde yok (ad bunu yazar, ödeme sürer).
- **Araştırma balonu (KARARLAR 110):** hedef Araştırma Masası'ysa `ContextButton` yuvaların yerine `ResearchBalloon`'u (`ctx.balloon`) gösterir; oyun durmaz. Karta basmak seçer ve basılı tutunca öder, kısa dokunuş yalnız seçer, sonra ekranın boş yerine basılı tutmak seçileni öder. "Tümü"nde kalkan parmak `research_menu_requested` yayar. Ödeme yine `HoldPayment` (`progress(t)` kartın çubuğu) ve `BuildSite.interact()`'tir. Lider masadan ayrılınca seçim sıfırlanır.
- Botlar ve testler `Player.try_interact()` ya da `interact()` ile basılı tutmadan öder.

## İnşa ve işçi akışı
1. Oyuncu bir inşa noktasında basılı tutup bedeli öder (B, `Interactable`; aşağıda "Bedel ve basılı tutma").
2. B kaynağı `ResourceManager.spend()` ile harcar, `Job.new(Job.Type.BUILD, site, iş_miktarı)` oluşturup `JobBoard.post()` eder, `construction_started` yayar.
3. D'nin işçileri `JobBoard.claim_nearest()` ile işi alır, hedefe yürür, her kare `job.add_work(delta * hız)` çağırır.
4. `job.completed` → B binayı oluşturur, `building_completed` yayar.
- Onarım (`RepairManager`): ilk `free_days` (3) gün odunsuz; sonra bir onarım, binaya harcanan odunun (kuruluş + seviyeler) `max_cost_ratio` (0,5) katını geçmez. **Büyük duvar onarımı (KARARLAR 110):** bedelsiz günlerden sonra canı `WallStakesConfig.big_repair_below` (0,5) altındaki duvara köylü kendiliğinden başlamaz (`needs_approval(bina)`); `BuildSite.repair_wall()` bedeli (`big_repair_cost()`: kendiliğinden onarımın harcayacağı odun) duvarın üstünde sunar, `approve()` öder, işi açar ve `Wall.repair_paid`'i (kayıtta `repair_paid`, yoksa false) tam cana kadar açık tutar. Sıra: onarım, kazık, yükseltme; odun yetmeyip kazık çakılabiliyorsa kazık öne geçer; gece sunulmaz. `NightPrep` adımı `repair`; uzaktan `BuildSiteVisual.badge()` `REPAIR` (çekiç) gösterir.
- D gelmeden test için B, hata ayıklama amaçlı "otomatik işçi" bayrağı (`@export var debug_auto_build`) kullanabilir.

## Birlik yönetimi sözleşmesi (D yazar, E kullanır)
`UnitManager` düğümü (`Systems/UnitManager`, `unit_manager` grubunda). E onu `get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)` ile bulur; yoksa (null) yönetim ekranı birlik bölümünü gizler.
```gdscript
func get_counts() -> Dictionary                 # {Const.ROLE_WORKER: 2, Const.ROLE_SOLDIER: 1}
func get_units(role: StringName = &"") -> Array # boş rol: hepsi
func change_role(from_role: StringName, to_role: StringName) -> bool  # bir birliği dönüştürür; olmadıysa false
func can_change_role(from_role: StringName, to_role: StringName) -> bool
```
Sinyaller (`EventBus`): `unit_spawned`, `unit_died`, `unit_disarmed`, `unit_fled`, `unit_role_changed(unit, role)`, `population_changed(counts)`, `survivor_rescued(unit)`.
Roller: `Const.ROLE_WORKER`, `Const.ROLE_SOLDIER` (doktor ve mühendis MVP sonrası).

**Kademeli kayıp (KARARLAR 109):**
- Can sıfırlanınca `HealthComponent.on_fatal(source) -> bool` ölümden önce sorulur; true dönerse `died` yayılmaz. `Unit` bunu `UnitManager.loss_of(unit)` ile yanıtlar: `&"disarm"`, `&"flee"` ya da `&"death"`.
- `disarm`: silah `drop_weapon(x)` ile duvarın içine konur (`DroppedWeapon`, `dropped_weapons` grubu), asker yaralı köylü olur, `disarmed_safe_sec` boyunca hedef alınmaz. `EventBus.unit_disarmed`; `unit_died` yayılmaz.
- `flee`: birlik o an `units` grubundan çıkar (`State.FLED`), rolü `SurvivorCamp.take_in(role)` ile yerleşim bölgesindeki kampın sırasına yazılır. `EventBus.unit_fled`. Ölümü dinleyen yeni kod bu sinyali de düşünmeli.
- Geri çağrılan kişi `Survivor.returning` / `Unit.returned` taşır: `survivor_rescued` yayılır ama istatistiğe ve morale sayılmaz.
- Kayıt: `unit_manager` → `weapons` (x listesi); `survivor_camp:*` → `people` ([rol, dönen mi]) ve `refugees` (roller). Eski kayıtta yoklar: silah yok, bekleyenler işçi, sıra boş. Almaya gidilen silah yazılmaz, giden köylü asker olarak yazılır.

## Kayıt sözleşmesi (F için)
Kaydedilecek her düğüm `saveable` grubunda olur ve şunları yazar:
```gdscript
func get_save_id() -> String          # benzersiz, sabit kimlik
func get_save_data() -> Dictionary    # yalnızca JSON'a uygun tipler
func load_save_data(data: Dictionary) -> void
```
Çalışma anında oluşan nesneler (binalar, birlikler) için kimlik, kendi yöneticisinin verisinde tutulur; F ayrıntıyı birlikte belirler.

## Aşama 9 sözleşmesi: Yerleşim, Hava, Ekipman (koordinatör)
- **Çarpan kaynakları:** `TechManager.modifier(key)` = araştırma × `Settlement` × `Weather` × `Equipment`. Kaynaklar `TechManager.register_source(self)` ile kayıtlı, `source_modifier(key) -> float` sağlar; değişince `TechManager.notify_changed(keys)`. `TechManager.clear()` yalnız araştırma çarpanlarını siler (`research_modifier(key)` yalnız araştırma).
- Yeni anahtarlar: `soldier_range` (asker menzili; sis ve Dürbün), `spitter_infection` (Spitter enfeksiyon olasılığı; Gaz Maskesi). Moral `build_speed`, `repair_speed`, `production_speed`, `soldier_damage`'ı; yağmur iş anahtarlarını; sis gece `soldier_range`, `tower_range` ve `zombie_range`'i çarpar.
- Moral `MoraleEventsConfig.loss_from_day` gününden önce düşmez. Enfeksiyon yalnız Hastane ayaktayken bulaşır (`InfectionConfig.needs_hospital`); Hastane yarayı da hızlı iyileştirir (`UnitStats.hospital_heal_mult`).
- `Settlement` (autoload, kayıt `settlement`): `morale` (0–100), `add_morale(delta, reason)` (`reason` Türkçe kaynak metin, `recent` listesine girer), `morale_tier()` (`&"low"/&"normal"/&"high"`), `population()`, `population_cap()`, `set_hq_level(level)` (Karargâh çağırır; 0 = yok), `can_accept_survivor(is_story)`. Veri `data/settlement/settlement.tres` (`SettlementConfig`). Sinyaller `morale_changed(value, tier)`, `population_cap_changed(cap)`.
- `Weather` (autoload, kayıt `weather`): `current`, `forecast` (`&"clear"/&"rain"/&"fog"`); gün doğumunda bugün = dünkü tahmin, yarın zarla. `block_fog` (final/Denek 0), `set_current`, `set_forecast`, `seed_rng`. Veri `data/weather/weather.tres` (`WeatherConfig`). Sinyaller `weather_changed`, `weather_forecast_changed`.
- `Equipment` (autoload, kayıt `equipment`): `catalog()`, `get_data(id)`, `has(id)`, `owned()`, `grant(id) -> bool`, `bonus(key) -> float` (ör. `bag_capacity`, `stamina_max`). Veri `data/equipment/*.tres` (`EquipmentData`: id, display_name, description, icon, modifiers, bonuses). Sinyal `equipment_found`.
- EventBus Aşama 9 blokları: `unit_infected/unit_cured` (A1), `player_stamina_changed`, `bag_changed`, `bag_deposited` (A3), `secret_found` (A4), `cutscene_started/finished` (B2).
- Ara sahne ve kayıt (B2): `test_map` → `Systems/CutsceneDirector`. Gruplar `cutscene_director`, `cutscene_player`, `recording_player`. Bayraklar `ara_sahne_<id>` (gösterildi), `kayit_<id>` (bulundu). Tekrar izleme kilidi Settings dosyasında `[cutscenes]`. Ekransızda ara sahne kendiliğinden oynamaz (`CutsceneDirector.autoplay_headless`). Android geri tuşu açık ara sahneyi geçer (`App.handle_back` → `&"skipped_cutscene"`). Seslendirme `assets/story/recordings/<id>_<tr|en>.ogg`.
- Bölgesel yükleme (B3): uzak bölge ve parçalar uyutulur (`region.gd`, `region_manager.gd`); bench `SCENARIO`/`REGIONS`. Bot `tools/sim/run_sim.sh <ad> [argümanlar]` geçici kopyada çalışır, depoya `override.cfg` yazmaz; `economy=1` stoğu doldurmaz.
- Kayıt: `LOAD_ORDER`'a `settlement`, `weather`, `equipment` (research'ten sonra) ve `secret:` (cache'ten sonra). 1.0.0 kayıtları bu alanlar olmadan açılır (varsayılanlar; test `test_asama9_temel.gd`).

## Sahiplik (kim hangi klasöre yazar)
| Bölüm | Klasörler |
|---|---|
| Koordinatör | `scripts/core/`, `scripts/components/`, `scripts/economy/resource_manager.gd`, `scripts/world/`, `project.godot`, `tools/`, `docs/` (rapor dosyaları hariç) |
| A. Oyuncu | `scripts/player/`, `scenes/player/`, `scenes/ui/touch_controls/`, `scripts/ui/touch_controls/`, `assets/characters/` |
| B. İnşa | `scripts/economy/` (resource_manager hariç), `scripts/buildings/`, `scenes/buildings/`, `scenes/world/pickups/`, `data/buildings/`, `assets/buildings/`, `assets/environment/` |
| C. Zombi | `scripts/ai/zombies/`, `scripts/combat/`, `scenes/enemies/`, `scenes/systems/wave_manager*`, `data/zombies/`, `assets/zombies/` |
| D. Birlik | `scripts/ai/units/`, `scenes/units/`, `scenes/systems/unit_manager*`, `data/units/`, `assets/units/` |
| E. Arayüz | `scripts/ui/` (touch_controls hariç), `scenes/ui/` (touch_controls hariç), `assets/ui/` |
| F. Kayıt | `scripts/save/`, `scenes/systems/save*` |
| H. Dünya | `scenes/world/regions/` (içerik; `region.gd` koordinatörün), `scripts/world/obstacles/`, `scenes/world/obstacles/`, `scripts/world/caches/`, `scenes/world/caches/`, `scenes/world/pickups/` (yeni kaynak türleri), `data/regions/`, `assets/environment/` |
| I. Ekonomi | `scripts/economy/` (resource_manager hariç), `scripts/buildings/`, `scenes/buildings/`, `data/buildings/`, `data/economy/`, `scenes/systems/economy*` |
| J. Birlikler | `scripts/ai/units/`, `scenes/units/`, `scenes/systems/unit_manager*`, `data/units/` |
| K. Arayüz 2 | `scripts/ui/` (touch_controls hariç), `scenes/ui/` (touch_controls hariç), `assets/ui/` |
| L. Keşif | `scripts/world/encounters/`, `scenes/world/encounters/`, `data/encounters/`; istisna: bölge sahnelerinde yalnız `Encounters` kapsayıcısı, `scripts/ai/zombies/` içinde geriye uyumlu küçük ekleme |
| M. Görev ve Diyalog | `scripts/quests/`, `scenes/systems/quest*`, `data/quests/`, `data/dialogues/`, `scripts/world/documents/`, `scenes/world/documents/` |
| N. Teknoloji | `scripts/research/`, `scenes/systems/research*`, `data/research/`, `scripts/buildings/`, `scenes/buildings/`, `data/buildings/`; istisna: `test_map` → `BuildSites`'a nokta eklemek, `scripts/ai/units/` ve `scripts/economy/` içinde `TechManager.modifier` okutan küçük eklemeler |
| O. Zombiler 2 | `scripts/ai/zombies/`, `scripts/combat/`, `scenes/enemies/`, `scenes/systems/wave_manager*`, `data/zombies/`, `scripts/world/encounters/`, `data/encounters/` |
| P. Dünya 2 | `scenes/world/regions/`, `scripts/world/obstacles/`, `scenes/world/obstacles/`, `scripts/world/caches/`, `scenes/world/caches/`, `scenes/world/pickups/`, `data/regions/`, `scripts/world/vehicle/`, `scenes/world/vehicle/` |
| Q. Hikâye İçeriği | `data/quests/`, `data/dialogues/`, `data/story/`, `scripts/story/`, `scenes/story/`, `scenes/systems/story*`; istisna: bölge sahnelerinde yalnız `StoryMarkers` altına belge/karakter eklemek ve `Survivors/<kemal,leyla,selim,erdem>` alanlarını ayarlamak, `test_map` → `Systems`'e StoryDirector ve kendi `Story` kapsayıcısı |
| R. Arayüz 3 | `scripts/ui/` (touch_controls hariç), `scenes/ui/` (touch_controls hariç), `assets/ui/`; istisna: `scripts/world/vehicle/` ve `scenes/world/vehicle/` içinde hedef tabelasını arayüzle değiştiren küçük ekleme |
| S. Görsel | `scripts/visual/`, `scenes/effects/`, `shaders/`, `scenes/world/regions/region_background.gd`; istisna: oyuncu, birlik, zombi, bina, toplanabilir, depo, engel, araç sahnelerine `VisualComponent` eklemek ve betiklerinde `play()/face()` çağrıları, `test_map`'e ışık/parallax kapsayıcısı |
| U. Ses | `scripts/audio/`, `data/audio/`, `scenes/systems/audio*`; istisna: olay sinyali olmayan yerlerde tek satırlık `AudioManager.play_sfx` çağrıları, `test_map` → `Systems`'e ses düzenleyicisi |
| W. Menü ve Android | `scripts/ui/menu/`, `scenes/ui/menu/`, `scripts/app/`; istisna: `project.godot` ana sahne ve `App` autoload kaydı (raporda yazılır), `scripts/ui/` içinde duraklatma düğmesi için küçük ekleme |
| T. Performans | `scripts/perf/`, `tools/bench/`, `scenes/bench/`; istisna: davranışı değiştirmeyen optimizasyonlar (zombi, birlik, bölge, dalga betikleri; `region_manager.gd`), kalite seviyesine bağlama |
| X1. Cila Arayüz | `scripts/ui/`, `scenes/ui/` (menu dahil), `assets/ui/`, `art/pixelbolt/ui/`, `tools/art/build_ui.sh`; istisna: `scripts/core/settings.gd` içinde ipucu API'si |
| X2. Cila Oyun | `scripts/visual/`, `scenes/effects/`, `shaders/`, `scripts/story/`, `data/story/`, `data/dialogues/`, `assets/buildings/` (ışık katmanları), `art/pixelbolt/buildings/`, `tools/art/build_bina.sh`; istisna: `WaveManager.add_extra`, bina kilitleri (`scripts/buildings/`, `data/buildings/`), zemin karoları için `test_map`/bölge sahneleri, `save_manager.gd` LOAD_ORDER |
| Y1. Dil: Altyapı ve Arayüz | `scripts/ui/` (menu dahil), `scenes/ui/`, `tools/i18n/`, `locale/en_ui.po`; istisna: diğer klasörlerde görünen metni `tr()` ile saran küçük değişiklikler (davranış değişmez) |
| Y2. Dil: İçerik | `locale/en_content.po`, `tools/i18n/content_*`; `data/` yalnız okunur (metin hatası bulunursa raporda) |
| Z. Denge | `data/zombies/`, `data/units/`, `data/buildings/` (sayılar), `data/research/` (etkiler), `data/economy/`; istisna: bulunan davranış hatasının düzeltilmesi (raporda) |
| A1. Moral ve Sağlık | `scripts/ai/units/`, `scenes/units/`, `scenes/systems/unit_manager*`, `data/units/`; istisna: Spitter isabeti bildirimi (`scripts/ai/zombies/`, `scripts/combat/`), `test_map` → `Systems` |
| A2. Binalar ve Nüfus | `scripts/buildings/`, `scenes/buildings/`, `data/buildings/`, `data/economy/`, `assets/buildings/`, `art/pixelbolt/buildings/`, `tools/art/build_bina.sh`; istisna: `test_map` → `BuildSites`, `survivor.gd`/`story_survivor.gd` sınır denetimi, `data/research/jenerator.tres`, `economy_manager.gd` |
| A3. Oyuncu 2 | `scripts/player/`, `scenes/player/`, `scripts/ui/touch_controls/`, `scenes/ui/touch_controls/`, `assets/characters/`, `scenes/world/pickups/`, `resource_pickup.gd`; istisna: `scripts/quests/` toplama sayımı |
| A4. Hava, Gizli, Ekipman | `scripts/visual/weather*`, `scenes/effects/weather*`, `data/weather/`, `data/equipment/`, `scripts/world/secrets/`, `scenes/world/secrets/`, `assets/environment/secrets/`, `assets/ui/equipment/`; istisna: bölgelerde `Secrets`, `test_map` hava düğümü, `scripts/audio/` yağmur, `WaveManager.next_wave_sides`, `scripts/story/` sis engeli, `data/quests/documents/` |
| B1. Arayüz 4 | `scripts/ui/` (menu dahil, touch_controls hariç), `scenes/ui/`, `assets/ui/`, `locale/en_ui.po`, `locale/en_content.po` (B1 bölümü) |
| B2. Ara Sahne | `scripts/story/cutscene*`, `scripts/story/recording*`, `scenes/story/`, `data/story/cutscenes/`, `data/story/recordings/`, `art/pixelbolt/cutscenes/`, `assets/story/`, `locale/en_content.po` (B2 bölümü); istisna: StoryDirector tetikleri, `StoryMarkers`, menüde tekrar izleme, belge arşivinde dinleme, sonsöz bekleme |
| B3. Performans 2 | `scripts/perf/`, `tools/bench/`, `scenes/bench/`, `tools/sim/`, `data/` (sayılar); istisna: `region_manager.gd`, `region.gd` (bölgesel yükleme) |
| G. Sanat | `docs/ART-BIBLE.md`, `docs/pixelbolt/`, `assets/palette/` |
Her bölüm ayrıca `tests/test_<bolum>.gd` ve `docs/bolumler/<bolum>-RAPOR.md` yazar.

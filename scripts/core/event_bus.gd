extends Node
## Sistemler arası ortak sinyaller. Sistemler birbirini doğrudan çağırmak yerine buradan haberleşir.
## Kural: her bölüm yalnızca kendi bloğuna sinyal ekler. Var olan sinyalin imzası değiştirilmez.

# --- Çekirdek (koordinatör) ---
signal day_started(day: int)
signal night_started(day: int)
## Karargâh yıkıldı (GameState yayar).
signal game_over(stats: Dictionary)
signal game_restart_requested
signal resource_changed(type: StringName, amount: int)
## Aşama 6: hikâye durumu (StoryState) ve teknoloji etkileri (TechManager).
signal story_flag_set(flag: StringName)
signal story_chapter_changed(chapter: int)
signal story_choice_made(key: StringName, value: StringName)
signal tech_modifier_changed(key: StringName, value: float)
## Diyalog sözleşmesi (DialogueData): isteyen yayar, diyalog kutusu gösterir ve bitince yayar.
signal dialogue_requested(dialogue: Resource)
## choice: seçilen seçeneğin sırası, seçenek yoksa -1.
signal dialogue_finished(dialogue_id: StringName, choice: int)
## Hikâye finali: Q yayar, R final ekranını gösterir (başlık + sonsöz metni + istatistikler).
signal story_ending_reached(ending_id: StringName, title: String, epilogue: String)

## Ayarlar değişti (Settings: ses düzeyi, kalite, FPS sınırı).
signal settings_changed

# --- A. Oyuncu ---
signal player_health_changed(current: float, maximum: float)
## Liderin canı bitti: düştü, çantası boşaldı. Oyun bitmez (KARARLAR 82).
signal player_died
## Düşen lider Karargâh'ta ayağa kalktı. bag_lost: düşerken çantası boş değildi.
signal player_revived(bag_lost: bool)
## Liderin üstündeki toplam mermi değişti (Aşama 1a; stoktaki mermi değil).
signal player_ammo_changed(total: int, capacity: int)
## Etkileşim alanındaki en yakın nesne değişti. null: yakında nesne yok.
signal interaction_target_changed(target: Node)
## Etkileşim yapılamadı (kaynak yetmiyor, kilitli, yer yok). reason: oyuncuya gösterilecek, çevrilmiş neden.
signal interaction_denied(target: Node, reason: String)

# --- B. Ekonomi ve İnşa ---
signal construction_started(site: Node)
signal building_completed(building: Node)
signal building_destroyed(building: Node)
## Bina zombiden hasar aldı (her darbede).
signal building_attacked(building: Node)

# --- C. Zombiler ---
signal wave_started(day: int, zombie_count: int)
signal wave_cleared(day: int)
signal zombie_died(zombie: Node)

# --- D. Birlikler ---
signal unit_spawned(unit: Node)
signal unit_died(unit: Node)
## Canı biten asker ölmedi: silahını düşürüp köylü oldu (KARARLAR 109; yeni rolü `unit_role_changed` ile de duyurulur).
signal unit_disarmed(unit: Node)
## Vurulan köylü, mühendis ya da doktor yerleşimden ayrıldı, kampa kaçıyor.
signal unit_fled(unit: Node)
## Bir askerin emri (peşinde / mevzide) değişti.
signal unit_orders_changed
signal unit_role_changed(unit: Node, role: StringName)
## Rol başına birlik sayısı değişti, ör. {&"worker": 2, &"soldier": 1}.
signal population_changed(counts: Dictionary)
## Bir hayatta kalan kurtarıldı (GameState.stats.rescued artar; kampa kaçıp geri çağrılan `Unit.returned` sayılmaz).
signal survivor_rescued(unit: Node)
## Keşifte bulunan kişi, yerleşimde yer olmadığı için yerleşimin kampına yollandı (KARARLAR 114).
signal survivor_sent_to_camp(survivor: Node)

# --- H. Dünya ve Bölgeler ---
## Oyuncu yeni bir bölgeye girdi.
signal region_entered(region: Node)
signal region_unlocked(region: Node)
## Bir bölge engeli (enkaz, köprü) temizlendi/onarıldı.
signal obstacle_cleared(obstacle: Node)
## Terk edilmiş depo arandı; loot: verilen kaynaklar {tür: miktar}.
signal cache_opened(cache: Node, loot: Dictionary)

# --- I. Ekonomi Genişlemesi ---
## Bir kaynağın depo kapasitesi değişti. capacity < 0: sınırsız.
signal resource_capacity_changed(type: StringName, capacity: int)
## Gün doğumunda yiyecek dağıtıldı. hungry > 0 ise o kadar kişi aç kaldı (KARARLAR #19).
signal food_distributed(fed: int, hungry: int)

# --- J. Birlikler Genişlemesi ---
signal unit_injured(unit: Node)
signal unit_healed(unit: Node)

# --- M. Görev ve Diyalog ---
signal quest_started(quest_id: StringName)
## progress/goal: etkin hedefin ilerlemesi (ör. 2/3 kurtarma).
signal quest_progressed(quest_id: StringName, progress: int, goal: int)
signal quest_completed(quest_id: StringName)
signal quest_failed(quest_id: StringName)
## Hikâye belgesi bulundu (belge arşivine eklendi).
signal document_found(document_id: StringName)

# --- N. Teknoloji ve Gelişim ---
signal research_started(research_id: StringName)
signal research_completed(research_id: StringName)
signal building_upgraded(building: Node, level: int)

# --- O. Yeni Zombiler ---

# --- P. Yeni Bölgeler ve Araç ---
## Araçla hızlı yolculuk yapıldı.
signal vehicle_traveled(region_id: StringName)

# --- Q. Hikâye İçeriği ---

# --- R. Arayüz 3 ---
## Araçtaki "Sür" noktasına dokunuldu: yolculuk hedef listesi açılsın (Vehicle yayar, VehicleMenu dinler).
signal vehicle_menu_requested(vehicle: Node)
## Araştırma balonunda "Tümü" seçildi: yönetim ekranı Araştırma sekmesinde açılsın (ManagementMenu dinler).
signal research_menu_requested

# --- S. Görsel ---

# --- U. Ses ---

# --- W. Menü ve Android ---

# --- T. Performans ---

# --- X. Cila ---

# --- Aşama 9: ortak (koordinatör) ---
## Moral değişti (0–100; kademe &"low" / &"normal" / &"high").
signal morale_changed(value: float, tier: StringName)
## Nüfus sınırı değişti (Karargâh seviyesi).
signal population_cap_changed(cap: int)
## Bugünün havası (&"clear" / &"rain" / &"fog").
signal weather_changed(kind: StringName)
## Yarının hava tahmini.
signal weather_forecast_changed(kind: StringName)
## Nadir ekipman bulundu.
signal equipment_found(equipment_id: StringName)

# --- A1. Moral ve Sağlık ---
signal unit_infected(unit: Node)
signal unit_cured(unit: Node)
## Enfekte birlik tedavi edilmezse `days_left` gün doğumu sonra ölecek (A1; HUD bildirimi B1).
signal unit_infection_warning(unit: Node, days_left: int)

# --- A2. Binalar ve Nüfus ---

# --- A3. Oyuncu: Koşu ve Çanta ---
signal player_stamina_changed(value: float, max_value: float)
## Çanta içeriği değişti ({&"wood": 3, ...}, kapasite birim olarak).
signal bag_changed(contents: Dictionary, capacity: int)
## Çanta depoya boşaltıldı.
signal bag_deposited(contents: Dictionary)

# --- A4. Hava, Gizli Alanlar, Ekipman ---
signal secret_found(region_id: StringName, secret_id: StringName)

# --- B2. Ara Sahneler ve Ses Kayıtları ---
signal cutscene_started(cutscene_id: StringName)
signal cutscene_finished(cutscene_id: StringName)

# --- Aşama 4: telsiz ikmali ve kilometre taşı bonusu (KARARLAR 115) ---
## İkmal sandığı Karargâh'ın yanına geldi (`big`: büyük ikmal).
signal supply_arrived(big: bool)
## Ödenmeyen ikmal gitti.
signal supply_left
## İkmal ödendi: bıraktığı kaynak ({StringName: int}, depoya sığan), kişi geldi mi, büyük ikmal mi.
signal supply_delivered(reward: Dictionary, person: bool, big: bool)
## Kilometre taşına ulaşıldı (&"hq2", &"hq3", &"outer"): seçilecek bir bonus bekliyor.
signal milestone_reached(milestone: StringName)
## Bonus seçildi (`MilestoneBonus.id`).
signal milestone_bonus_chosen(bonus_id: StringName)

# --- E. Arayüz ---

# --- F. Kayıt ---
signal save_completed(ok: bool)
signal load_completed(ok: bool)

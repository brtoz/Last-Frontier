extends Node
## Sistemler arası ortak sinyaller. Sistemler birbirini doğrudan çağırmak yerine buradan haberleşir.
## Kural: her bölüm yalnızca kendi bloğuna sinyal ekler. Var olan sinyalin imzası değiştirilmez.

# --- Çekirdek (koordinatör) ---
signal day_started(day: int)
signal night_started(day: int)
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
signal player_died
## Etkileşim alanındaki en yakın nesne değişti. null: yakında nesne yok.
signal interaction_target_changed(target: Node)

# --- B. Ekonomi ve İnşa ---
signal construction_started(site: Node)
signal building_completed(building: Node)
signal building_destroyed(building: Node)

# --- C. Zombiler ---
signal wave_started(day: int, zombie_count: int)
signal wave_cleared(day: int)
signal zombie_died(zombie: Node)

# --- D. Birlikler ---
signal unit_spawned(unit: Node)
signal unit_died(unit: Node)
signal unit_role_changed(unit: Node, role: StringName)
## Rol başına birlik sayısı değişti, ör. {&"worker": 2, &"soldier": 1}.
signal population_changed(counts: Dictionary)
## Bir hayatta kalan kurtarıldı (GameState.stats.rescued artar).
signal survivor_rescued(unit: Node)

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

# --- S. Görsel ---

# --- U. Ses ---

# --- W. Menü ve Android ---
## Duraklatma menüsü istendi (yönetim ekranındaki Duraklat düğmesi).
signal pause_menu_requested

# --- T. Performans ---

# --- X. Cila ---

# --- E. Arayüz ---

# --- F. Kayıt ---
signal save_completed(ok: bool)
signal load_completed(ok: bool)

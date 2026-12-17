extends Node
## Sistemler arası ortak sinyaller. Sistemler birbirini doğrudan çağırmak yerine buradan haberleşir.
## Kural: her bölüm yalnızca kendi bloğuna sinyal ekler. Var olan sinyalin imzası değiştirilmez.

# --- Çekirdek (koordinatör) ---
signal day_started(day: int)
signal night_started(day: int)
signal game_over(stats: Dictionary)
signal game_restart_requested
signal resource_changed(type: StringName, amount: int)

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

# --- E. Arayüz ---

# --- F. Kayıt ---
signal save_completed(ok: bool)
signal load_completed(ok: bool)

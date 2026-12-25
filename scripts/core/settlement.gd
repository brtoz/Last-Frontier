extends Node
## Yerleşim durumu (autoload, Aşama 9): moral ve nüfus sınırı (KARARLAR 56, 63).
## Moral, `TechManager` çarpan kaynağıdır: iş ve hasar anahtarlarını moral kademesine göre çarpar.
## Olaylar (`add_morale`) A1'in bağladığı yerlerden gelir; Karargâh (A2) `set_hq_level` çağırır.
## Kayıt kimliği `settlement`. Sözleşme: `docs/MIMARI.md` → Yerleşim sözleşmesi.

const CONFIG_PATH := "res://data/settlement/settlement.tres"
const TIER_LOW := &"low"
const TIER_NORMAL := &"normal"
const TIER_HIGH := &"high"

var config: SettlementConfig
var morale := 60.0
## Karargâh seviyesi; 0: Karargâh yok.
var hq_level := 0
## Son moral olayları: {"reason": String, "delta": float, "day": int}, en yenisi sonda.
var recent: Array[Dictionary] = []

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	if ResourceLoader.exists(CONFIG_PATH):
		config = load(CONFIG_PATH) as SettlementConfig
	if config == null:
		config = SettlementConfig.new()
	reset()
	TechManager.register_source(self)

func reset() -> void:
	morale = config.start_morale
	hq_level = 0
	recent.clear()

# --- Moral ---
## Morali değiştirir (0–100). `reason` arayüzde gösterilecek Türkçe kaynak metindir (tr() ile çizilir).
func add_morale(delta: float, reason: String = "") -> void:
	var old_tier := morale_tier()
	morale = clampf(morale + delta, 0.0, 100.0)
	if reason != "":
		recent.append({"reason": reason, "delta": delta, "day": DayNightManager.day})
		while recent.size() > config.recent_events_max:
			recent.pop_front()
	EventBus.morale_changed.emit(morale, morale_tier())
	if morale_tier() != old_tier:
		TechManager.notify_changed(config.work_keys + config.damage_keys)

func set_morale(value: float) -> void:
	add_morale(value - morale)

func morale_tier() -> StringName:
	if morale < config.low_threshold:
		return TIER_LOW
	if morale > config.high_threshold:
		return TIER_HIGH
	return TIER_NORMAL

## TechManager çarpan kaynağı.
func source_modifier(key: StringName) -> float:
	var tier := morale_tier()
	if tier == TIER_NORMAL:
		return 1.0
	if config.work_keys.has(key):
		return config.work_mult_low if tier == TIER_LOW else config.work_mult_high
	if config.damage_keys.has(key):
		return config.damage_mult_low if tier == TIER_LOW else config.damage_mult_high
	return 1.0

# --- Nüfus ---
## Yaşayan birlik sayısı.
func population() -> int:
	var n := 0
	for u in get_tree().get_nodes_in_group(Const.GROUP_UNITS):
		if not u.has_method(&"is_alive") or u.is_alive():
			n += 1
	return n

func population_cap() -> int:
	return cap_at(hq_level)

## Karargâh `level` seviyesindeyken nüfus sınırı (0: Karargâh yok).
func cap_at(level: int) -> int:
	if level <= 0 or config.hq_caps.is_empty():
		return config.no_hq_cap
	return config.hq_caps[mini(level, config.hq_caps.size()) - 1]

func set_hq_level(level: int) -> void:
	if level == hq_level:
		return
	hq_level = level
	EventBus.population_cap_changed.emit(population_cap())

## Yeni hayatta kalan katılabilir mi? Hikâye karakterleri sınırı aşar (KARARLAR 63).
func can_accept_survivor(is_story: bool = false) -> bool:
	return is_story or population() < population_cap()

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "settlement"

func get_save_data() -> Dictionary:
	return {"morale": morale, "hq_level": hq_level, "recent": recent.duplicate(true)}

func load_save_data(data: Dictionary) -> void:
	reset()
	morale = clampf(float(data.get("morale", config.start_morale)), 0.0, 100.0)
	hq_level = int(data.get("hq_level", 0))
	for e in data.get("recent", []):
		if e is Dictionary:
			recent.append(e)
	EventBus.morale_changed.emit(morale, morale_tier())
	EventBus.population_cap_changed.emit(population_cap())
	TechManager.notify_changed(config.work_keys + config.damage_keys)

extends Node
## Oturum geneli durum ve istatistikler ("Sığınak düştü" ekranı, GDD 5.4). Oyun yalnız Karargâh yıkılınca
## biter (KARARLAR 82); liderin düşmesi bitirmez (Player).

var is_game_over := false
var stats := {
	"rescued": 0,
	"quests_completed": 0,
	"zombies_killed": 0,
	"play_time_sec": 0.0,
}

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)
	EventBus.building_destroyed.connect(_on_building_destroyed)
	EventBus.zombie_died.connect(func(_z: Node) -> void: stats.zombies_killed += 1)
	# Kampa kaçıp geri çağrılan kişi yeni kurtarılmış sayılmaz (KARARLAR 109).
	EventBus.survivor_rescued.connect(func(u: Node) -> void: stats.rescued += 0 if u is Unit and (u as Unit).returned else 1)
	EventBus.quest_completed.connect(func(_q: StringName) -> void: stats.quests_completed += 1)
	EventBus.game_restart_requested.connect(restart)

func _process(delta: float) -> void:
	if not is_game_over and not get_tree().paused:
		stats.play_time_sec += delta

func _on_building_destroyed(building: Node) -> void:
	var b := building as Building
	if is_game_over or b == null or b.data == null or b.data.id != SettlementBounds.HQ_ID:
		return
	is_game_over = true
	var summary := stats.duplicate()
	summary["day"] = DayNightManager.day
	summary["resources"] = ResourceManager.get_all()
	EventBus.game_over.emit(summary)

## Tüm autoload'ları sıfırlar ve ana sahneyi yeniden yükler.
func restart() -> void:
	reset()
	ResourceManager.reset()
	DayNightManager.reset()
	JobBoard.reset()
	RegionManager.reset()
	StoryState.reset()
	TechManager.reset()
	Settlement.reset()
	Weather.reset()
	Equipment.reset()
	get_tree().paused = false
	get_tree().reload_current_scene.call_deferred()  # basılan düğme kendi dokunuşu işlenirken silinmesin

func reset() -> void:
	is_game_over = false
	for key in stats:
		stats[key] = 0.0 if key == "play_time_sec" else 0

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "game_state"

func get_save_data() -> Dictionary:
	return {"stats": stats.duplicate()}

func load_save_data(data: Dictionary) -> void:
	for key in data.get("stats", {}):
		if stats.has(key):
			stats[key] = data.stats[key]

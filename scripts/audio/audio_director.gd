class_name AudioDirector
extends Node
## Ses düzenleyicisi (U): EventBus olaylarını seslere, gündüz/gece/hikâye durumlarını müziğe,
## oyuncunun bölgesini ortam sesine bağlar. Olayı olmayan sesleri (adım, atış, saldırı, düğme)
## düğüm eklenince bağlanan sinyallerden alır; başka bölümün betiğine dokunmaz.

## Olay → ses kimliği (yalnız konum gerektirmeyen düz eşleşmeler).
const SIMPLE_EVENTS := {
	&"wave_started": &"sfx_wave_warning",
	&"wave_cleared": &"sfx_wave_cleared",
	&"unit_injured": &"sfx_unit_hurt",
	&"unit_healed": &"sfx_unit_healed",
	&"quest_started": &"sfx_quest_start",
	&"quest_completed": &"sfx_quest_done",
	&"quest_failed": &"sfx_quest_fail",
	&"document_found": &"sfx_document",
	&"dialogue_requested": &"sfx_dialogue_open",
	&"research_completed": &"sfx_research_done",
	&"vehicle_traveled": &"sfx_vehicle_travel",
	&"obstacle_cleared": &"sfx_obstacle_cleared",
	&"region_unlocked": &"sfx_region_unlocked",
	&"survivor_rescued": &"sfx_rescue",
	&"cache_opened": &"sfx_cache_open",
	&"building_upgraded": &"sfx_upgrade",
	&"construction_started": &"sfx_build_start",
	&"building_completed": &"sfx_build_done",
	&"building_destroyed": &"sfx_building_collapse",
	&"unit_died": &"sfx_unit_death",
	&"player_died": &"sfx_player_death",
	&"game_over": &"sfx_game_over",
	&"day_started": &"sfx_dawn",
	&"night_started": &"sfx_nightfall",
}

## Yürüme sesi aralığı (sn) ve en düşük yatay hız.
@export var step_interval := 0.36
@export var step_min_speed := 20.0
## Yağmur açık mı. A4: `Weather` yağmura dönünce `weather_changed` ile kendiliğinden açılır/kapanır.
@export var rain := false:
	set(v):
		rain = v
		if is_inside_tree():
			AudioManager.set_weather(&"rain" if rain else &"")
## Denek 0 gecesi / final gecesi / hikâye durumları için müzik durumu yeniden hesaplanır.
var is_night := false
var ending_reached := false
var game_over := false
var decision_dialogue := false

var _step_timer := 0.0
var _last_health := -1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"audio_director")
	for sig: StringName in SIMPLE_EVENTS:
		_connect_simple(sig, SIMPLE_EVENTS[sig])
	EventBus.zombie_died.connect(_on_zombie_died)
	EventBus.player_health_changed.connect(_on_player_health)
	EventBus.day_started.connect(func(_d: int) -> void: _set_night(false))
	EventBus.night_started.connect(func(_d: int) -> void: _set_night(true))
	EventBus.region_entered.connect(_on_region_entered)
	EventBus.dialogue_requested.connect(_on_dialogue_requested)
	EventBus.dialogue_finished.connect(func(_i: StringName, _c: int) -> void:
		decision_dialogue = false
		update_music())
	EventBus.story_flag_set.connect(func(_f: StringName) -> void: update_music())
	EventBus.story_ending_reached.connect(_on_ending)
	EventBus.game_over.connect(func(_s: Dictionary) -> void:
		game_over = true
		update_music())
	EventBus.game_restart_requested.connect(_on_restart)
	EventBus.interaction_denied.connect(_on_interaction_denied)
	get_tree().node_added.connect(_on_node_added)
	is_night = DayNightManager.is_night()
	update_music()
	AudioManager.set_night_ambience(is_night)
	if RegionManager.current_region != null:
		AudioManager.set_ambience(RegionManager.current_region.id)
	# A4: hava olayına bağlı yağmur sesi.
	EventBus.weather_changed.connect(_on_weather_changed)
	rain = Weather.current == Weather.RAIN
	AudioManager.set_weather(&"rain" if rain else &"")

func _on_weather_changed(kind: StringName) -> void:
	rain = kind == Weather.RAIN

func _connect_simple(sig: StringName, id: StringName) -> void:
	# Sinyallerin parametre sayısı farklı (0-2); ilk parametre konumlu düğümse ses orada çalar.
	Signal(EventBus, sig).connect(func(a: Variant = null, _b: Variant = null) -> void: _play_simple(id, a))

func _play_simple(id: StringName, arg: Variant) -> void:
	var pos: Variant = null
	if is_instance_valid(arg) and arg is Node2D:
		pos = (arg as Node2D).global_position
	AudioManager.play_sfx(id, pos)

func _on_zombie_died(zombie: Node) -> void:
	var id := &"sfx_zombie_death"
	if zombie is Zombie and (zombie as Zombie).stats != null and (zombie as Zombie).stats.id == &"denek0":
		id = &"sfx_denek0_death"
	_play_simple(id, zombie)

func _on_player_health(current: float, _maximum: float) -> void:
	if _last_health >= 0.0 and current < _last_health and current > 0.0:
		AudioManager.play_sfx(&"sfx_player_hurt")
	_last_health = current

# --- Müzik ---

func _set_night(night: bool) -> void:
	is_night = night
	AudioManager.set_night_ambience(night)
	update_music()

func _on_dialogue_requested(d: Resource) -> void:
	var dd := d as DialogueData
	if dd != null and not dd.choices.is_empty():
		decision_dialogue = true
		update_music()

func _on_ending(_id: StringName, _title: String, _epilogue: String) -> void:
	ending_reached = true
	AudioManager.play_ui(&"sfx_ending")
	update_music()

func _on_restart() -> void:
	game_over = false
	ending_reached = false
	decision_dialogue = false
	update_music()

## Öncelik: final > hikâye > gece > gündüz. Game Over'da müzik söner.
func desired_music() -> StringName:
	if game_over:
		return &""
	if ending_reached or (is_night and StoryState.has_flag(&"final_gecesi") and not StoryState.has_flag(&"final_gecesi_tamam")):
		return &"final"
	if decision_dialogue or (is_night and StoryState.has_flag(&"denek0_gecesi") and not StoryState.has_flag(&"denek0_olduruldu")):
		return &"story"
	return &"night" if is_night else &"day"

func update_music() -> void:
	AudioManager.set_music(desired_music())

# --- Ortam ---

func _on_region_entered(region: Node) -> void:
	if region is Region:
		AudioManager.set_ambience((region as Region).id)

# --- Olayı olmayan sesler ---

func _process(delta: float) -> void:
	_step_timer -= delta
	if _step_timer > 0.0 or get_tree().paused:
		return
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as CharacterBody2D
	if player != null and player.is_on_floor() and absf(player.velocity.x) >= step_min_speed:
		_step_timer = step_interval
		AudioManager.play_sfx(&"sfx_step", player.global_position)

func _on_node_added(n: Node) -> void:
	if n is AttackComponent:
		(n as AttackComponent).attacked.connect(_on_attacked.bind(n))
	elif n is Zombie:
		(n as Zombie).roared.connect(_on_roared.bind(n))
	elif n is BaseButton:
		(n as BaseButton).pressed.connect(_on_button_pressed)

func _on_interaction_denied(_target: Node, _reason: String) -> void:
	AudioManager.play_ui(&"ui_deny")

func _on_button_pressed() -> void:
	AudioManager.play_ui(&"ui_click")

func _on_attacked(_target: Node, _damage: float, comp: AttackComponent) -> void:
	var owner_node := comp.get_parent() as Node2D
	if owner_node == null:
		return
	var id := &"sfx_zombie_attack"
	if owner_node is Unit:
		id = &"sfx_melee_hit" if (owner_node as Unit).melee else &"sfx_rifle_shot"
	elif owner_node is Zombie and (owner_node as Zombie).stats != null and (owner_node as Zombie).stats.ranged:
		id = &"sfx_spitter_spit"
	elif owner_node is Player:
		id = &"sfx_rifle_shot"
	elif not owner_node is Zombie:
		return
	AudioManager.play_sfx(id, owner_node.global_position)

func _on_roared(_affected: int, z: Node2D) -> void:
	if is_instance_valid(z):
		AudioManager.play_sfx(&"sfx_denek0_roar", z.global_position)

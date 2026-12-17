class_name Player
extends CharacterBody2D
## Oyuncu karakteri (GDD 5). Yalnızca sağa/sola yürür; saldıramaz.
## Girdi eylemleri: move_left, move_right, interact (dokunmatik kontroller de bu eylemleri tetikler).

@export var speed := 110.0
@export var gravity := 900.0
## Doğuşta PlayerSpawn işaretçisinin konumuna yerleş.
@export var use_spawn_marker := true
## Karakter yarı genişliği (harita sınırında durma payı).
@export var half_width := 8.0
## Kameranın karakterin yukarısına kayması. -90: zemin (y = 0) 640x360 ekranda ~%75 yüksekliğe gelir (ART-BIBLE).
## Offset değil konum kullanılır: Camera2D offset'i limitlerden sonra uygulandığı için zemini ekran dışına itiyordu.
@export var camera_offset_y := -90.0
@export var camera_smoothing := 6.0

var current_target: Interactable = null
var is_dead := false
var bounds_left := -2000.0
var bounds_right := 2000.0

@onready var health: HealthComponent = $HealthComponent
@onready var interact_area: Area2D = $InteractArea
@onready var camera: Camera2D = $Camera2D

func _ready() -> void:
	add_to_group(Const.GROUP_PLAYER)
	add_to_group(Const.GROUP_SAVEABLE)
	_find_world_nodes()
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	health.max_health = Balance.PLAYER_MAX_HEALTH
	health.set_health(Balance.PLAYER_MAX_HEALTH)
	camera.position = Vector2(0, camera_offset_y)
	camera.limit_bottom = int(-camera_offset_y + 180.0)
	camera.position_smoothing_enabled = camera_smoothing > 0.0
	camera.position_smoothing_speed = camera_smoothing
	camera.limit_left = int(bounds_left)
	camera.limit_right = int(bounds_right)

func _find_world_nodes() -> void:
	var root: Node = owner if owner != null else get_tree().current_scene
	if root == null:
		return
	var left := root.get_node_or_null("WorldBounds/Left") as Node2D
	var right := root.get_node_or_null("WorldBounds/Right") as Node2D
	if left != null:
		bounds_left = left.global_position.x
	if right != null:
		bounds_right = right.global_position.x
	var spawn := root.get_node_or_null("PlayerSpawn") as Node2D
	if use_spawn_marker and spawn != null:
		global_position = spawn.global_position

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	var axis := 0.0 if is_dead else Input.get_axis("move_left", "move_right")
	velocity.x = axis * speed
	move_and_slide()
	apply_bounds()
	_refresh_target()

## Karakteri harita sınırları içinde tutar.
func apply_bounds() -> void:
	var lo := bounds_left + half_width
	var hi := bounds_right - half_width
	if position.x < lo or position.x > hi:
		position.x = clampf(position.x, lo, hi)
		velocity.x = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		try_interact()

## Seçili nesneyle etkileşir. Etkileşim olduysa true.
func try_interact() -> bool:
	if is_dead or current_target == null or not is_instance_valid(current_target):
		return false
	current_target.interact(self)
	return true

func _refresh_target() -> void:
	var candidates: Array = []
	if not is_dead:
		candidates.assign(interact_area.get_overlapping_areas())
	update_target(candidates)

## Adaylar arasından en yakın ve etkileşilebilir olanı seçer; değiştiyse sinyal yayar.
func update_target(candidates: Array) -> void:
	_set_target(pick_target(candidates))

func pick_target(candidates: Array) -> Interactable:
	var best: Interactable = null
	var best_dist := INF
	for c in candidates:
		if not is_instance_valid(c) or not c is Interactable:
			continue
		var it := c as Interactable
		if not it.can_interact(self):
			continue
		var d := global_position.distance_squared_to(it.global_position)
		if d < best_dist:
			best_dist = d
			best = it
	return best

func _set_target(t: Interactable) -> void:
	if t == current_target:
		return
	current_target = t
	EventBus.interaction_target_changed.emit(t)

func _on_health_changed(current: float, maximum: float) -> void:
	EventBus.player_health_changed.emit(current, maximum)

func _on_died() -> void:
	if is_dead:
		return
	is_dead = true
	velocity.x = 0.0
	_set_target(null)
	EventBus.player_died.emit()

# --- Kayıt sözleşmesi (F) ---
func get_save_id() -> String:
	return "player"

func get_save_data() -> Dictionary:
	return {"x": global_position.x, "y": global_position.y, "health": health.health}

func load_save_data(data: Dictionary) -> void:
	global_position = Vector2(float(data.get("x", global_position.x)), float(data.get("y", global_position.y)))
	velocity = Vector2.ZERO
	var hp := float(data.get("health", health.max_health))
	if hp > 0.0:
		health.set_health(hp)
	camera.reset_smoothing()

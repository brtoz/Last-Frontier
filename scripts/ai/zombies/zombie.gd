class_name Zombie
extends CharacterBody2D
## Temel zombi (GDD 9.2, 9.3). Türü `stats` (ZombieStats) belirler; sahne: scenes/enemies/zombie.tscn.
##
## Durumlar: IDLE, WALK, ATTACK, RETREAT, DEAD.
## Hedef önceliği (her fizik karesinde yeniden seçilir):
##   1. Önündeki bina: hareket ederken çarptığı `buildings` grubundaki gövde (katman 5).
##   2. Algı menzilindeki (`detect_range`) en yakın canlı birlik/oyuncu: ona yürür, menzildeyse vurur.
##   3. Yerleşim merkezi (`settlement_x`, varsayılan x = 0): oraya yürür, varınca IDLE.
## Gün doğunca (`day_started`) RETREAT: doğduğu kenara (`spawn_x`) yürür ve sessizce silinir
## (zombie_died yaymaz). Ölünce zombie_died yayar ve `death_linger_sec` sonra kendini siler.

signal state_changed(state: State)

enum State { IDLE, WALK, ATTACK, RETREAT, DEAD }

const TARGET_GROUPS: Array[StringName] = [Const.GROUP_UNITS, Const.GROUP_PLAYER]
## Hedef x'e bu kadar yaklaşınca varılmış sayılır.
const ARRIVE_TOLERANCE := 4.0

@export var stats: ZombieStats
## Yürünecek yerleşim merkezi.
@export var settlement_x := 0.0
## Geri çekilirken gidilecek kenar. WaveManager doğum noktasına ayarlar.
var spawn_x := 0.0

var state: State = State.IDLE
## Şu anki saldırı/kovalama hedefi (bina, birlik veya oyuncu). Yoksa null.
var target: Node2D = null

var _blocking_building: Node2D = null
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)

@onready var health: HealthComponent = $HealthComponent
@onready var attack: AttackComponent = $AttackComponent
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Polygon2D = $Visual

func _ready() -> void:
	add_to_group(Const.GROUP_ZOMBIES)
	collision_layer = Const.layer_bit(Const.LAYER_ENEMIES)
	collision_mask = Const.layer_bit(Const.LAYER_WORLD) | Const.layer_bit(Const.LAYER_BUILDINGS)
	if stats == null:
		stats = ZombieStats.new()
	_apply_stats()
	health.died.connect(_die)
	EventBus.day_started.connect(_on_day_started)

func _apply_stats() -> void:
	health.max_health = stats.max_health
	health.health = stats.max_health
	attack.configure(stats.damage, stats.attack_range, stats.attack_cooldown)
	# Şekil örnekler arasında paylaşılmasın diye her zombiye yeni şekil.
	var rect := RectangleShape2D.new()
	rect.size = stats.body_size
	_shape.shape = rect
	_shape.position = Vector2(0, -stats.body_size.y * 0.5)
	var hw := stats.body_size.x * 0.5
	var h := stats.body_size.y
	_visual.polygon = PackedVector2Array([Vector2(-hw, -h), Vector2(hw, -h), Vector2(hw, 0), Vector2(-hw, 0)])
	_visual.color = stats.color

func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if not is_on_floor():
		velocity.y += _gravity * delta
	else:
		velocity.y = 0.0

	if state == State.RETREAT:
		_do_retreat()
	elif GameState.is_game_over:
		_set_state(State.IDLE)
		velocity.x = 0.0
	else:
		_think()
		_act()

	move_and_slide()
	_blocking_building = _find_blocking_building()

## Hedef ve durum seçimi (öncelik sırası sınıf açıklamasında).
func _think() -> void:
	if Targeting.is_alive(_blocking_building):
		target = _blocking_building
		_set_state(State.ATTACK)
		return
	var near := Targeting.nearest_in_groups(get_tree(), TARGET_GROUPS, global_position, stats.detect_range)
	if near:
		target = near
		_set_state(State.ATTACK if attack.is_in_range(near) else State.WALK)
		return
	target = null
	if absf(settlement_x - global_position.x) > ARRIVE_TOLERANCE:
		_set_state(State.WALK)
	else:
		_set_state(State.IDLE)

func _act() -> void:
	match state:
		State.WALK:
			var goal_x := target.global_position.x if target else settlement_x
			velocity.x = _dir_to(goal_x) * stats.move_speed
		State.ATTACK:
			if target and target.is_in_group(Const.GROUP_BUILDINGS):
				# Duvara dayanmaya devam et ki temas (ve hedef) korunsun.
				velocity.x = _dir_to(target.global_position.x) * stats.move_speed
				attack.try_attack(target, true)
			else:
				velocity.x = 0.0
				attack.try_attack(target)
		_:
			velocity.x = 0.0
	if velocity.x != 0.0:
		_visual.scale.x = signf(velocity.x)

func _do_retreat() -> void:
	target = null
	if absf(spawn_x - global_position.x) <= ARRIVE_TOLERANCE:
		queue_free()
		return
	velocity.x = _dir_to(spawn_x) * stats.move_speed

## Son move_and_slide'da çarpılan canlı bina; yoksa null.
func _find_blocking_building() -> Node2D:
	for i in get_slide_collision_count():
		var body := get_slide_collision(i).get_collider() as Node2D
		if body and body.is_in_group(Const.GROUP_BUILDINGS) and Targeting.is_alive(body):
			return body
	return null

func _dir_to(x: float) -> float:
	var dx := x - global_position.x
	return 0.0 if absf(dx) <= ARRIVE_TOLERANCE else signf(dx)

func _set_state(s: State) -> void:
	if state == s:
		return
	state = s
	state_changed.emit(s)

## Doğduğu kenara çekilip kaybolur (gün doğumu kararı, raporda onay bekliyor).
func retreat() -> void:
	if state == State.DEAD:
		return
	_set_state(State.RETREAT)
	attack.enabled = false

func _on_day_started(_day: int) -> void:
	retreat()

func _die() -> void:
	if state == State.DEAD:
		return
	_set_state(State.DEAD)
	target = null
	velocity = Vector2.ZERO
	attack.enabled = false
	remove_from_group(Const.GROUP_ZOMBIES)
	_shape.set_deferred("disabled", true)
	_visual.modulate = Color(0.4, 0.4, 0.4, 0.7)
	EventBus.zombie_died.emit(self)
	if stats.death_linger_sec <= 0.0:
		queue_free()
	else:
		get_tree().create_timer(stats.death_linger_sec).timeout.connect(queue_free)

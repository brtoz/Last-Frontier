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
## Dolaşma kipinde yalnızca oyuncu hedeflenir (KARARLAR: kurtarılanlar ve işçiler güvende).
const ROAM_TARGET_GROUPS: Array[StringName] = [Const.GROUP_PLAYER]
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

## Gündüz dolaşma kipi (L, Keşif Tehlikeleri): yerleşime yürümez, `roam_home_x` çevresinde dolaşır,
## `roam_aggro_range` içine giren oyuncuya saldırır (birliklere değil), `roam_leash` dışına çıkmaz ve hedefi
## kaybettikten `roam_return_delay` sn sonra noktasına döner. Gün doğunca geri çekilmez.
var roam_enabled := false
var roam_home_x := 0.0
var roam_wander_radius := 40.0
var roam_aggro_range := 100.0
var roam_leash := 180.0
var roam_return_delay := 4.0
var roam_speed_factor := 0.4
var _roam_lost_time := 0.0
var _roam_returning := false
var _roam_goal_x := 0.0
var _roam_wait := 0.0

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
	if roam_enabled:
		_think_roam()
		return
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
			var goal_x := target.global_position.x if target else (_roam_goal_x if roam_enabled else settlement_x)
			var speed := stats.move_speed
			if roam_enabled and target == null:
				speed *= roam_speed_factor if not _roam_returning else 1.0
			velocity.x = _dir_to(goal_x) * speed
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

## Gündüz dolaşma kipinde hedef/durum seçimi. Binalara saldırmaz, yerleşime yürümez.
func _think_roam() -> void:
	var delta := get_physics_process_delta_time()
	var near := Targeting.nearest_in_groups(get_tree(), ROAM_TARGET_GROUPS, global_position, roam_aggro_range)
	if near and absf(near.global_position.x - roam_home_x) > roam_leash:
		near = null
	if near:
		target = near
		_roam_lost_time = 0.0
		_roam_returning = false
		_set_state(State.ATTACK if attack.is_in_range(near) else State.WALK)
		return
	target = null
	_roam_lost_time += delta
	if _roam_lost_time >= roam_return_delay and absf(global_position.x - roam_home_x) > roam_wander_radius:
		_roam_returning = true
	if _roam_returning:
		_roam_goal_x = roam_home_x
		if absf(roam_home_x - global_position.x) <= ARRIVE_TOLERANCE + roam_wander_radius * 0.25:
			_roam_returning = false
			_roam_wait = 0.0
		else:
			_set_state(State.WALK)
			return
	# Noktanın çevresinde rastgele dolaş.
	if _roam_wait > 0.0:
		_roam_wait -= delta
		_set_state(State.IDLE)
		return
	if absf(_roam_goal_x - global_position.x) <= ARRIVE_TOLERANCE or absf(_roam_goal_x - roam_home_x) > roam_wander_radius:
		_roam_goal_x = roam_home_x + randf_range(-roam_wander_radius, roam_wander_radius)
		_roam_wait = randf_range(0.5, 2.0)
		_set_state(State.IDLE)
		return
	_set_state(State.WALK)

## Gündüz dolaşma kipini açar (EncounterPoint çağırır).
func enable_roam(home_x: float, wander_radius: float, aggro_range: float, leash: float, return_delay: float) -> void:
	roam_enabled = true
	roam_home_x = home_x
	roam_wander_radius = wander_radius
	roam_aggro_range = aggro_range
	roam_leash = leash
	roam_return_delay = return_delay
	_roam_goal_x = home_x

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
	if roam_enabled:
		return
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

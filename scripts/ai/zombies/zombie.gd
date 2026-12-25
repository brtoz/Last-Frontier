class_name Zombie
extends CharacterBody2D
## Temel zombi (GDD 9.2, 9.3). Türü `stats` (ZombieStats) belirler; sahne: scenes/enemies/zombie.tscn.
##
## Durumlar: IDLE, WALK, ATTACK, RETREAT, DEAD.
## Hedef önceliği (her fizik karesinde yeniden seçilir):
##   1. Önündeki bina: hareket ederken çarptığı `buildings` grubundaki gövde (katman 5).
##   2. Algı menzilindeki (`detect_range`) en yakın canlı birlik/oyuncu: ona yürür, menzildeyse vurur.
##   3. Yerleşimin kalbi (`settlement_x`; dalgada Karargâh'ın x'i): oraya yürür. Kurulu Karargâh yolunu
##      keser (katman 5) ve 1. sıradan vurulur; kurulmamışsa varınca IDLE.
## Gün doğunca (`day_started`) RETREAT: doğduğu kenara (`spawn_x`) yürür ve sessizce silinir
## (zombie_died yaymaz). Ölünce zombie_died yayar ve `death_linger_sec` sonra kendini siler.

signal state_changed(state: State)
## Kükreme (Denek 0) yayıldığında; etkilenen zombi sayısıyla.
signal roared(affected: int)

enum State { IDLE, WALK, ATTACK, RETREAT, DEAD }

const TARGET_GROUPS: Array[StringName] = [Const.GROUP_UNITS, Const.GROUP_PLAYER]
## Dolaşma kipinde oyuncu ve duvarın dışında ona eşlik eden askerler hedeflenir (KARARLAR 114); kurtarılanlar, işçiler ve
## eve dönen yaralılar güvendedir. Grubu `Unit` yönetir.
const GROUP_ROAM_BAIT := &"roam_bait"
const ROAM_TARGET_GROUPS: Array[StringName] = [Const.GROUP_PLAYER, GROUP_ROAM_BAIT]
const BUILDING_GROUPS: Array[StringName] = [Const.GROUP_BUILDINGS]
## Hedef x'e bu kadar yaklaşınca varılmış sayılır.
const ARRIVE_TOLERANCE := 4.0
## Karargâh'ın yarı genişliği (px): bu kadar yakındaki zombi binanın içindedir.
const HQ_REACH := 33.0

@export var stats: ZombieStats
## Yürünecek yerleşim merkezi.
@export var settlement_x := 0.0
## Hedef varken daha yakın hedef arama aralığı (sn, T: düşük frekanslı düşünme). Hedef yokken, ölünce
## ya da menzilden çıkınca hemen aranır. 0: her fizik karesinde arar.
@export var retarget_interval := 0.1
## Geri çekilirken gidilecek kenar. WaveManager doğum noktasına ayarlar.
var spawn_x := 0.0

var state: State = State.IDLE
## Şu anki saldırı/kovalama hedefi (bina, birlik veya oyuncu). Yoksa null.
var target: Node2D = null

## Gündüz dolaşma kipi (L, Keşif Tehlikeleri): yerleşime yürümez, `roam_home_x` çevresinde dolaşır,
## `roam_aggro_range` içine giren oyuncuya ve duvarın dışında onun peşindeki ya da eşlikteki askere (`GROUP_ROAM_BAIT`,
## KARARLAR 114) saldırır; öteki birliklere değil. `roam_leash` dışına çıkmaz ve hedefi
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

## Hücum (final gecesinin sonu, `WaveManager`): menzilli tür de binaların önünde durmaz, yerleşimin kalbine yürür;
## yalnız yolunu kesen binayı ve menziline giren birliği vurur.
var charging := false

var _blocking_building: Node2D = null
## Kükremeyle gelen hız artışı (O): kalan süre ve çarpan.
var _haste_time := 0.0
var _haste_mult := 1.0
var _roar_timer := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
## Düşük frekanslı hedef arama (T): kalan süre, bu karede yeni arama yapılacak mı, yuva başına son sonuç.
var _retarget_left := 0.0
var _retarget_now := true
var _search_cache: Array = [null, null, null]

@onready var health: HealthComponent = $HealthComponent
@onready var attack: AttackComponent = $AttackComponent
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _visual: Polygon2D = $Visual

## Duvar aşma (GDD 4.2): sıçrama hızı ve iç durum.
const CLIMB_HOP := 150.0
## >= 0 ise `stats.climb_delay` yerine geçer (WaveManager: ilk gece).
var climb_delay_override := -1.0
var _climb_wait := 0.0
var _climbing := false
var _climb_dir := 1.0
var _climb_until_x := 0.0

func _ready() -> void:
	add_to_group(Const.GROUP_ZOMBIES)
	collision_layer = Const.layer_bit(Const.LAYER_ENEMIES)
	collision_mask = Const.layer_bit(Const.LAYER_WORLD) | Const.layer_bit(Const.LAYER_BUILDINGS)
	if stats == null:
		stats = ZombieStats.new()
	_apply_stats()
	health.died.connect(_die)
	_roar_timer = stats.roar_interval
	# Aramalar zombiler arasında karelere yayılsın (hepsi aynı karede aramasın).
	_retarget_left = retarget_interval * float(get_instance_id() % 7) / 7.0
	if stats.ranged:
		attack.deferred_damage = true
		attack.fired.connect(_on_fired)
	EventBus.day_started.connect(_on_day_started)

func _apply_stats() -> void:
	health.max_health = stats.max_health
	health.health = stats.max_health
	attack.configure(stats.damage, stats.attack_range, stats.attack_cooldown)
	attack.building_multiplier = stats.building_damage_mult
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

	if _haste_time > 0.0:
		_haste_time -= delta
		if _haste_time <= 0.0:
			_haste_mult = 1.0
	if stats.roar_interval > 0.0 and state != State.RETREAT and not GameState.is_game_over:
		_roar_timer -= delta
		if _roar_timer <= 0.0:
			_roar_timer = stats.roar_interval
			roar()

	if _climbing:
		_do_climb()
	elif state == State.RETREAT:
		_do_retreat()
	elif GameState.is_game_over:
		_set_state(State.IDLE)
		velocity.x = 0.0
	else:
		_think()
		_act()

	move_and_slide()
	_blocking_building = _find_blocking_building()
	_update_climb_wait(delta)

## Hedef ve durum seçimi (öncelik sırası sınıf açıklamasında).
func _think() -> void:
	_retarget_left -= get_physics_process_delta_time()
	_retarget_now = _retarget_left <= 0.0
	if _retarget_now:
		_retarget_left = retarget_interval
	if roam_enabled:
		_think_roam()
		return
	if stats.ranged:
		_think_ranged()
		return
	if Targeting.is_alive(_blocking_building):
		target = _blocking_building
		_set_state(State.ATTACK)
		return
	var detect := stats.detect_range if stats.unit_detect_range < 0.0 else stats.unit_detect_range
	var near := _search(0, TARGET_GROUPS, detect)
	if near:
		target = near
		_set_state(State.ATTACK if attack.is_in_range(near) else State.WALK)
		return
	target = null
	# Karargâh zombinin üstüne kurulduysa temas algılanmayabilir: içindeyken de ona vurur.
	var hq := SettlementBounds.headquarters(get_tree())
	if hq != null and absf(hq.global_position.x - global_position.x) <= HQ_REACH:
		target = hq
		_set_state(State.ATTACK)
	elif absf(settlement_x - global_position.x) > ARRIVE_TOLERANCE:
		_set_state(State.WALK)
	else:
		_set_state(State.IDLE)

## Menzilli tür (Spitter): menzildeki birlik/oyuncuyu (duvarın arkasında olsa da) önce vurur, yoksa
## menzildeki en yakın binayı. Bina hedefken `hold_distance`'a kadar yaklaşır, yaklaşınca durur.
## Hedef yoksa yerleşime yürür.
func _think_ranged() -> void:
	var pos := global_position
	attack.attack_range = ranged_range()
	var unit := _search(0, TARGET_GROUPS, attack.attack_range)
	if unit:
		target = unit
		_set_state(State.ATTACK)
		return
	var building: Node2D = null
	if not charging:
		building = _search(1, BUILDING_GROUPS, attack.attack_range)
	elif Targeting.is_alive(_blocking_building):
		building = _blocking_building
	if building:
		target = building
		_set_state(State.ATTACK)
		return
	var seen := _search(2, TARGET_GROUPS, stats.detect_range)
	target = seen
	var goal_x := seen.global_position.x if seen else settlement_x
	if absf(goal_x - pos.x) > ARRIVE_TOLERANCE:
		_set_state(State.WALK)
	else:
		_set_state(State.IDLE)

## Menzilli türün o anki menzili. Sis askerlerinki kadar bunu da kısaltır (KARARLAR 95).
func ranged_range() -> float:
	return stats.attack_range * _range_mult()

func _range_mult() -> float:
	return TechManager.modifier(&"zombie_range")

func _act() -> void:
	match state:
		State.WALK:
			var goal_x := target.global_position.x if target else (_roam_goal_x if roam_enabled else settlement_x)
			var speed := _speed()
			if roam_enabled and target == null:
				speed *= roam_speed_factor if not _roam_returning else 1.0
			velocity.x = _dir_to(goal_x) * speed
		State.ATTACK:
			if stats.ranged and not roam_enabled:
				# Bina hedefken hold_distance'a kadar yaklaşır; birlik hedefken durur.
				var close_enough := target == null or not target.is_in_group(Const.GROUP_BUILDINGS) \
					or absf(target.global_position.x - global_position.x) <= stats.hold_distance * _range_mult()
				velocity.x = 0.0 if close_enough else _dir_to(target.global_position.x) * _speed()
				attack.try_attack(target)
			elif target and target.is_in_group(Const.GROUP_BUILDINGS):
				# Duvara dayanmaya devam et ki temas (ve hedef) korunsun.
				velocity.x = _dir_to(target.global_position.x) * _speed()
				attack.try_attack(target, true)
			else:
				velocity.x = 0.0
				attack.try_attack(target)
		_:
			velocity.x = 0.0
	if velocity.x != 0.0:
		_visual.scale.x = signf(velocity.x)

## Düşük frekanslı en yakın hedef araması (T). Hedef yokken her karede arar (yeni gelene hemen tepki);
## hedef varken yalnızca yeni arama karesinde (`_retarget_now`, daha yakını için) ya da hedef
## ölmüş/menzilden çıkmışsa arar, aksi hâlde aynı hedefi döndürür.
func _search(slot: int, groups: Array[StringName], max_distance: float) -> Node2D:
	# Tipsiz: yuvadaki düğüm silinmiş olabilir (tipli değişkene atanınca betik hatası olur).
	var c: Variant = _search_cache[slot]
	if _retarget_now or c == null or not Targeting.is_alive(c) \
			or absf((c as Node2D).global_position.x - global_position.x) > max_distance:
		c = TargetIndex.nearest_in_groups(get_tree(), groups, global_position, max_distance)
		_search_cache[slot] = c
	return c

## Anlık yürüme hızı (kükreme hızlandırmasıyla).
func _speed() -> float:
	return stats.move_speed * (_haste_mult if _haste_time > 0.0 else 1.0)

func apply_haste(mult: float, duration: float) -> void:
	_haste_mult = maxf(_haste_mult if _haste_time > 0.0 else 1.0, mult)
	_haste_time = maxf(_haste_time, duration)

func is_hasted() -> bool:
	return _haste_time > 0.0

## Kükreme (Denek 0): yakındaki (dolaşmayan) zombileri hızlandırır. Döner: etkilenen sayısı.
func roar() -> int:
	var n := 0
	for node in get_tree().get_nodes_in_group(Const.GROUP_ZOMBIES):
		var z := node as Zombie
		if z == null or z == self or z.roam_enabled or not Targeting.is_alive(z):
			continue
		if absf(z.global_position.x - global_position.x) <= stats.roar_radius:
			z.apply_haste(stats.roar_speed_mult, stats.roar_duration)
			n += 1
	roared.emit(n)
	return n

## Menzilli saldırı: yer tutucu asit topu hedefe uçar, varınca hasar verir.
func _on_fired(t: Node, dmg: float) -> void:
	var parent := get_parent()
	if parent == null or not t is Node2D:
		return
	# T: asit topları havuzdan (her atışta yeni düğüm yerine).
	var pool := NodePool.get_pool(self, &"acid", func() -> Node: return AcidProjectile.new())
	var ball := pool.acquire() as AcidProjectile
	ball.target = t as Node2D
	ball.damage = dmg
	ball.speed = stats.projectile_speed
	ball.source = self
	ball.global_position = global_position + Vector2(0, -stats.body_size.y * 0.7)

## Gündüz dolaşma kipinde hedef/durum seçimi. Binalara saldırmaz, yerleşime yürümez.
func _think_roam() -> void:
	var delta := get_physics_process_delta_time()
	# Öndeki askere kilitlenen zombi, asker ayakta ve yakındayken ondan kopmaz (KARARLAR 114): lider yanından geçebilir.
	var near: Node2D = null
	var held := target as Node2D
	if held != null and Targeting.is_alive(held) and held.is_in_group(GROUP_ROAM_BAIT) \
			and absf(held.global_position.x - global_position.x) <= roam_aggro_range:
		near = held
	else:
		near = TargetIndex.nearest_in_groups(get_tree(), ROAM_TARGET_GROUPS, global_position, roam_aggro_range)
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
	velocity.x = _dir_to(spawn_x) * _speed()

## Son move_and_slide'da çarpılan canlı bina; yoksa null.
## Duvara dayanma süresini sayar; `stats.climb_delay` dolunca duvarın üstünden aşmaya başlar.
func _update_climb_wait(delta: float) -> void:
	var climb_delay := climb_delay_override if climb_delay_override >= 0.0 else stats.climb_delay
	if climb_delay <= 0.0 or _climbing or state == State.RETREAT or state == State.DEAD:
		return
	var b := _blocking_building
	var d: Variant = b.get("data") if b != null else null
	if d == null or String(d.id) != "wall":
		_climb_wait = maxf(_climb_wait - delta, 0.0)
		return
	_climb_wait += delta
	if _climb_wait < climb_delay:
		return
	_climb_wait = 0.0
	_climbing = true
	_climb_dir = _dir_to(settlement_x) if not is_equal_approx(global_position.x, settlement_x) else 1.0
	var wall_half := 8.0
	var cs := b.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs != null and cs.shape is RectangleShape2D:
		wall_half = (cs.shape as RectangleShape2D).size.x * 0.5
	_climb_until_x = b.global_position.x + _climb_dir * (wall_half + stats.body_size.x * 0.5 + 2.0)
	collision_mask = Const.layer_bit(Const.LAYER_WORLD)
	velocity.y = -CLIMB_HOP
	target = null
	_set_state(State.WALK)

## Aşma sırasında binalarla çarpışmaz, yerleşime doğru ilerler; duvarı geçince çarpışma geri gelir.
func _do_climb() -> void:
	velocity.x = _climb_dir * _speed()
	if (global_position.x - _climb_until_x) * _climb_dir >= 0.0:
		_climbing = false
		collision_mask = Const.layer_bit(Const.LAYER_WORLD) | Const.layer_bit(Const.LAYER_BUILDINGS)

func is_climbing() -> bool:
	return _climbing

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
	# Duvarın içinde kalan zombi dışarı çıkabilsin (yoksa gündüz içeride takılı kalır).
	_climbing = false
	collision_mask = Const.layer_bit(Const.LAYER_WORLD)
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
	if stats.death_flag != &"":
		StoryState.set_flag(stats.death_flag)
	EventBus.zombie_died.emit(self)
	if stats.death_linger_sec <= 0.0:
		queue_free()
	else:
		get_tree().create_timer(stats.death_linger_sec).timeout.connect(queue_free)

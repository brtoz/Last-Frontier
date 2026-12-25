class_name PlayerGun
extends Node2D
## Liderin silahı (Aşama 1a, KARARLAR 80). Oyuncu sahnesinde "Gun" adlı çocuk; atışı oyuncunun
## `AttackComponent`'i yapar. Lider yalnız dururken menzildeki zombiye kendiliğinden ateş eder; gece de
## gündüz de aynı kural geçerlidir. Mermi stoktan (`Const.RES_AMMO`) değil, liderin kendi taşıdığından gider.
## Kurulu Karargâh'ın yanında, çatışma yokken mermi ve can bedava dolar. Sayılar: data/player/leader.tres.
## Toplam değişince `EventBus.player_ammo_changed(total, capacity)` yayılır (HUD). Şarjör, liderin
## başının üstünde küçük mermilerle çizilir.

const NODE_NAME := "Gun"
const CONFIG: LeaderConfig = preload("res://data/player/leader.tres")
const ZOMBIE_GROUPS: Array[StringName] = [Const.GROUP_ZOMBIES]
## Namlunun ayak hizasına göre yeri (sağa bakarken).
const MUZZLE := Vector2(14, -19)
const TRACER_SEC := 0.06
const TRACER_COLOR := Color("#ffe9a0")
## Karargâh yanında dolum adımı (sn).
const REFILL_STEP := 0.25
## Şarjör göstergesi: mermi boyu, aralık, yer (y) ve atış bitince görünür kalma süresi (sn).
const PIP := Vector2(2, 4)
const PIP_GAP := 1.0
const PIPS_Y := -54.0
const PIPS_LINGER := 1.5

@export var config: LeaderConfig = CONFIG

## Şarjördeki ve yedekteki mermi.
var magazine := 0
var reserve := 0
## Şu anki hedef; yürürken, ölüyken ve menzil boşken null.
var target: Node2D = null
## Şarjör doldurmaya kalan süre; 0: doldurmuyor.
var reload_left := 0.0

var _stand_time := 0.0
var _retarget_left := 0.0
## Son atıştan ya da yaradan beri geçen süre.
var _calm_time := 0.0
var _refill_wait := 0.0
var _ammo_debt := 0.0
var _tracer_left := 0.0
var _tracer_end := Vector2.ZERO
var _pips_left := 0.0

var _body: Node2D
var _attack: AttackComponent
var _health: HealthComponent

static func of(node: Node) -> PlayerGun:
	return node.get_node_or_null(NODE_NAME) as PlayerGun if node != null else null

func _ready() -> void:
	_body = get_parent() as Node2D
	_attack = _body.get_node("AttackComponent") as AttackComponent
	_health = HealthComponent.of(_body)
	_attack.configure(config.damage, config.attack_range, config.cooldown)
	_attack.attacked.connect(_on_attacked)
	_health.damaged.connect(func(_a: float, _s: Node) -> void: _calm_time = 0.0)
	_calm_time = config.calm_delay
	fill()

func total() -> int:
	return magazine + reserve

func is_reloading() -> bool:
	return reload_left > 0.0

func fill() -> void:
	set_ammo(config.magazine_size, config.ammo_max - config.magazine_size)

func set_ammo(in_magazine: int, in_reserve: int) -> void:
	magazine = clampi(in_magazine, 0, config.magazine_size)
	reserve = clampi(in_reserve, 0, config.ammo_max - magazine)
	reload_left = 0.0
	_changed()

## Oyuncu her fizik adımında çağırır. `active`: lider sağ ve oyun sürüyor. Hedefi döner.
func tick(delta: float, active: bool, speed_x: float) -> Node2D:
	_calm_time += delta
	_fade(delta)
	if not active:
		target = null
		return null
	_tick_reload(delta)
	_tick_refill(delta)
	if absf(speed_x) > config.stand_speed:
		target = null
		_stand_time = 0.0
		return null
	_stand_time += delta
	_find_target(delta)
	if target != null and _stand_time >= config.aim_time and magazine > 0 and not is_reloading():
		_attack.try_attack(target)
	return target

## Hedef ölünceye ya da menzilden çıkıncaya dek korunur (hasar dağılmasın); belirgin biçimde daha yakını çıkarsa değişir.
func _find_target(delta: float) -> void:
	# Tipsiz: hedef silinmiş olabilir.
	var old: Variant = target
	var keep := Targeting.is_alive(old) and _attack.is_in_range(old)
	_retarget_left -= delta
	if keep and _retarget_left > 0.0:
		return
	_retarget_left = config.retarget_interval
	var near := TargetIndex.nearest_in_groups(get_tree(), ZOMBIE_GROUPS, _body.global_position, config.attack_range)
	if not keep or (near != null and _attack.distance_to(near) + config.retarget_margin < _attack.distance_to(old)):
		target = near

## Şarjör bitince hemen, yarımsa ortalık sakinleşince dolar.
func _tick_reload(delta: float) -> void:
	if is_reloading():
		reload_left -= delta
		if reload_left <= 0.0:
			reload_left = 0.0
			var n := mini(config.magazine_size - magazine, reserve)
			magazine += n
			reserve -= n
			_show_pips()
		queue_redraw()
	elif reserve > 0 and (magazine <= 0 or (magazine < config.magazine_size and target == null and _calm_time >= config.calm_delay)):
		reload_left = config.reload_time

## Kurulu Karargâh'ın yanında, son çatışmadan `calm_delay` sonra mermi ve can dolar.
func _tick_refill(delta: float) -> void:
	_refill_wait -= delta
	if _refill_wait > 0.0:
		return
	_refill_wait = REFILL_STEP
	var hurt := _health.health < _health.max_health
	if _calm_time < config.calm_delay or (total() >= config.ammo_max and not hurt) or not is_near_hq():
		_ammo_debt = 0.0
		return
	if hurt:
		_health.heal(config.heal_per_sec * REFILL_STEP)
	if total() < config.ammo_max:
		_ammo_debt += config.ammo_per_sec * REFILL_STEP
		var n := mini(int(_ammo_debt), config.ammo_max - total())
		if n > 0:
			_ammo_debt -= n
			reserve += n
			_changed()
			if total() >= config.ammo_max:
				AudioManager.play_sfx(&"sfx_gather_ammo", _body.global_position)

## Lider duruyor ve son atıştan ya da yaradan beri `calm_delay` geçti mi.
func is_resting() -> bool:
	return _stand_time > 0.0 and _calm_time >= config.calm_delay

func is_near_hq() -> bool:
	var hq := SettlementBounds.headquarters(get_tree())
	return hq != null and absf(hq.global_position.x - _body.global_position.x) <= config.refill_radius

func _on_attacked(t: Node, _damage: float) -> void:
	magazine = maxi(magazine - 1, 0)
	_calm_time = 0.0
	_tracer_end = to_local((t as Node2D).global_position + Vector2(0, -14))
	_tracer_left = TRACER_SEC
	_show_pips()
	_changed()

func _changed() -> void:
	queue_redraw()
	EventBus.player_ammo_changed.emit(total(), config.ammo_max)

# --- Çizim ---
func _show_pips() -> void:
	_pips_left = PIPS_LINGER
	queue_redraw()

func _fade(delta: float) -> void:
	if _tracer_left > 0.0:
		_tracer_left -= delta
		if _tracer_left <= 0.0:
			queue_redraw()
	if _pips_left > 0.0 and target == null and not is_reloading():
		_pips_left -= delta
		if _pips_left <= 0.0:
			queue_redraw()

func is_gauge_visible() -> bool:
	return _pips_left > 0.0 or is_reloading()

func _draw() -> void:
	if _tracer_left > 0.0:
		var from := Vector2(MUZZLE.x * signf(_tracer_end.x), MUZZLE.y)
		if absf(_tracer_end.x) > MUZZLE.x:
			draw_line(from, _tracer_end, TRACER_COLOR, 1.0)
	if not is_gauge_visible():
		return
	var n := config.magazine_size
	var w := n * PIP.x + (n - 1) * PIP_GAP
	var at := Vector2(-floorf(w * 0.5), PIPS_Y)
	draw_rect(Rect2(at - Vector2.ONE, Vector2(w, PIP.y) + Vector2(2, 2)), Color(UiStyle.INK, 0.7))
	if is_reloading():
		# Doldururken: soldan sağa dolan çubuk.
		draw_rect(Rect2(at, Vector2(roundf(w * (1.0 - reload_left / config.reload_time)), PIP.y)), UiStyle.STONE_LIGHT)
		return
	for i in n:
		var c := UiStyle.LAMP if i < magazine else (UiStyle.BAD if total() == 0 else UiStyle.STONE_DARK)
		draw_rect(Rect2(at + Vector2(i * (PIP.x + PIP_GAP), 0), PIP), c)

# --- Kayıt (oyuncunun kayıt verisinin "gun" alanı) ---
func to_save() -> Dictionary:
	return {"magazine": magazine, "reserve": reserve}

## Eski kayıtta alan yoksa lider dolu mermiyle başlar.
func from_save(data: Variant) -> void:
	if data is Dictionary and data.has("magazine"):
		set_ammo(int(data.get("magazine", 0)), int(data.get("reserve", 0)))
	else:
		fill()

class_name SurvivorCamp
extends Node2D
## Hayatta kalan kampı: bir çadır. Sıradan işçiler burada 1-2 kişi olarak, rastgele belirir ve oyuncunun
## gelip onları yerleşime almasını bekler (Survivor: "Kurtar"). Her sabah, bekleyen sayısı sınırın
## altındaysa `spawn_chance` olasılıkla yeni kişiler gelir. Kurtarılan kişi kamptan ayrılır.
## Gece bekleyenler çadıra girip gizlenir (işe alınamazlar), gün doğunca çıkarlar.
## Kayıt: bekleyen kişi sayısı ve sıradaki kimlik numarası.

const GROUP := &"survivor_camps"

## Kayıt kimliği; boşsa düğüm adı. Haritada benzersiz olmalı.
@export var camp_id := ""
## Kampta aynı anda bekleyebilecek en çok kişi.
@export var max_waiting := 2
## Oyun başında kampta bulunan kişi sayısı aralığı.
@export var initial_min := 1
@export var initial_max := 2
## Her sabah yeni kişilerin gelme olasılığı ve gelen kişi sayısı aralığı.
@export_range(0.0, 1.0) var spawn_chance := 0.6
@export var arrive_min := 1
@export var arrive_max := 2
## Kişilerin çadırın çevresine dağılma yarıçapı (px).
@export var spread := 34.0
## Bekleyenler arasındaki en az aralık (px): üst üste durup tek kişi gibi görünmesinler.
@export var min_gap := 18.0
## Çadıra girip çıkarkenki yürüme hızı (px/sn).
@export var walk_speed := 30.0
## Kamptaki bir işçiyi işe almanın bedeli (Kingdom tarzı: aç insanı doyurup yanına alırsın).
@export var recruit_cost: Dictionary = {"food": 2}
@export var survivor_scene: PackedScene = preload("res://scenes/units/survivor.tscn")
## Çadır görseli (tek kare); yoksa yer tutucu çokgen görünür.
@export var texture_path := "res://assets/environment/survivor_camp/survivor_camp.png"

var _next := 0
## Kişi → çadırın önündeki yeri (x) ve süren yürüyüşü.
var _homes := {}
var _walks := {}
var _pending_load := false
var _rng := RandomNumberGenerator.new()

@onready var _people: Node2D = $People
@onready var _sprite: Sprite2D = $Sprite
@onready var _placeholder: Node2D = $Placeholder

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	_rng.randomize()
	_load_visual()
	EventBus.day_started.connect(_on_day_started)
	EventBus.night_started.connect(func(_day: int) -> void: _shelter_all(true))
	EventBus.survivor_rescued.connect(_on_survivor_rescued)
	# Kayıt yüklemesi gelirse (aynı kare) kişiler ona göre kurulur; gelmezse ilk grup belirir.
	_pending_load = true
	_deferred_initial.call_deferred()

func _load_visual() -> void:
	var tex: Texture2D = load(texture_path) as Texture2D if ResourceLoader.exists(texture_path) else null
	_sprite.visible = tex != null
	_placeholder.visible = tex == null
	if tex:
		_sprite.texture = tex
		_sprite.centered = false
		_sprite.offset = Vector2(-roundf(tex.get_width() * 0.5), -tex.get_height())
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _deferred_initial() -> void:
	if not _pending_load:
		return
	_pending_load = false
	_add_people(_rng.randi_range(initial_min, maxi(initial_min, initial_max)))

func get_camp_id() -> String:
	return camp_id if camp_id != "" else String(name)

## Kampta bekleyen (kurtarılmamış) kişiler.
func waiting() -> Array[Survivor]:
	var out: Array[Survivor] = []
	for c in _people.get_children():
		if c is Survivor and not (c as Survivor).rescued and not c.is_queued_for_deletion():
			out.append(c)
	return out

func waiting_count() -> int:
	return waiting().size()

func _add_people(n: int) -> int:
	var added := 0
	for i in n:
		if waiting_count() >= max_waiting:
			break
		var s := survivor_scene.instantiate() as Survivor
		_next += 1
		s.survivor_id = "kamp_%s_%d" % [get_camp_id(), _next]
		s.name = "Kisi%d" % _next
		s.role = Const.ROLE_WORKER
		s.recruit_cost = recruit_cost.duplicate()
		s.position = Vector2(_free_x(), 0.0)
		_people.add_child(s)
		_homes[s] = s.position.x
		if DayNightManager.is_night():
			_shelter(s, true, false)
		added += 1
	return added

## Çadırın çevresinde bekleyenlerden en az `min_gap` uzak bir yer (birkaç denemede bulunamazsa sonuncusu).
func _free_x() -> float:
	var x := 0.0
	for i in 20:
		x = _rng.randf_range(-spread, spread)
		if waiting().all(func(s: Survivor) -> bool: return absf(float(_homes.get(s, s.position.x)) - x) >= min_gap):
			break
	return x

# --- Gece ---
func _shelter_all(inside: bool) -> void:
	for s in waiting():
		if s.sheltered != inside:
			_shelter(s, inside)

## Kişi çadırın kapısına yürüyüp görünmez olur; gün doğunca kapıdan yerine döner. `walk` false: hemen.
func _shelter(s: Survivor, inside: bool, walk := true) -> void:
	s.set_sheltered(inside)
	var old: Variant = _walks.get(s)
	if old is Tween:
		(old as Tween).kill()
	s.visible = true
	var goal: float = 0.0 if inside else _homes.get(s, 0.0)
	if not walk:
		s.position.x = goal
		s.visible = not inside
		return
	var visual := VisualComponent.of(s)
	visual.face(goal - s.position.x)
	visual.play(&"walk")
	var tw := s.create_tween()
	_walks[s] = tw
	tw.tween_property(s, "position:x", goal, absf(goal - s.position.x) / walk_speed)
	tw.tween_callback(func() -> void:
		visual.play(&"idle")
		s.visible = not inside)

func _on_day_started(_day: int) -> void:
	_shelter_all(false)
	if waiting_count() >= max_waiting or _rng.randf() > spawn_chance:
		return
	_add_people(_rng.randi_range(arrive_min, maxi(arrive_min, arrive_max)))

## Kurtarılan kişi kamptan ayrılır (düğümü silinir; birlik olarak yerleşime katılmıştır).
func _on_survivor_rescued(_unit: Node) -> void:
	for c in _people.get_children():
		if c is Survivor and (c as Survivor).rescued:
			_forget(c)
			c.queue_free()

func _forget(s: Node) -> void:
	_homes.erase(s)
	_walks.erase(s)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "survivor_camp:" + get_camp_id()

func get_save_data() -> Dictionary:
	return {"waiting": waiting_count(), "next": _next}

func load_save_data(data: Dictionary) -> void:
	_pending_load = false
	for c in _people.get_children():
		_forget(c)
		_people.remove_child(c)
		c.queue_free()
	_next = int(data.get("next", 0))
	var n := clampi(int(data.get("waiting", 0)), 0, max_waiting)
	# Bekleyenler yeni kimlikle kurulur; kimlik sayacı ilerlemeye devam eder.
	_add_people(n)

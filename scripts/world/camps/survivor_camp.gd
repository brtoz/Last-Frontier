class_name SurvivorCamp
extends Node2D
## Hayatta kalan kampı: bir çadır. Sıradan işçiler burada 1-2 kişi olarak, rastgele belirir ve oyuncunun
## gelip onları yerleşime almasını bekler (Survivor: "Kurtar"). Her sabah, bekleyen sayısı sınırın
## altındaysa `spawn_chance` olasılıkla yeni kişiler gelir (bir gün önce telsiz ikmaliyle kişi geldiyse gelmez,
## `SupplyManager`). Kurtarılan kişi kamptan ayrılır.
## Yerleşimden kaçanlar (KARARLAR 109): vurulan köylü, mühendis ve doktor kampın sırasına yazılır (`take_in`), gün
## doğunca boş yere oturur ve eski rolüyle geri çağrılır. Kamp doluysa sırada bekler: yer açılan ilk sabah çıkar,
## kimse yitmez, `max_waiting` aşılmaz. Kaçan geldiği sabah o kampa yabancı gelmez.
## Keşifte bulunanlar (KARARLAR 114): yerleşimde yer yokken bulunan sıradan kişi buraya yollanır (`take_found`). Kampta yer
## varsa gündüz hemen belirir, yoksa sıraya yazılır; kendi rolüyle, kampın bedeliyle işe alınır, yabancı gibi sayılır.
## Gece bekleyenler çadıra girip gizlenir (işe alınamazlar), gün doğunca çıkarlar.
## Kayıt: bekleyen kişiler (sayı, rol, kaçıp dönen mi), kaçanların ve bulunanların sırası, sıradaki kimlik numarası.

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
## Yerleşimden kaçıp boş yer bekleyenlerin rolleri (önce mühendis ve doktorlar).
var _refugees: Array[StringName] = []
## Keşifte bulunup kampta yer bekleyenlerin rolleri.
var _found: Array[StringName] = []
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
		_add_person(Const.ROLE_WORKER)
		added += 1
	return added

func _add_person(role: StringName, returning := false) -> void:
	var s := survivor_scene.instantiate() as Survivor
	_next += 1
	s.survivor_id = "kamp_%s_%d" % [get_camp_id(), _next]
	s.name = "Kisi%d" % _next
	s.role = role
	s.returning = returning
	s.recruit_cost = recruit_cost.duplicate()
	s.position = Vector2(_free_x(), 0.0)
	_people.add_child(s)
	_homes[s] = s.position.x
	if DayNightManager.is_night():
		_shelter(s, true, false)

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

func _on_day_started(day: int) -> void:
	_shelter_all(false)
	if _seat_refugees() > 0:
		return
	# Dün telsiz ikmaliyle biri geldiyse bu sabah kampa yeni kimse gelmez (KARARLAR 115): iki kaynak üst üste binmesin.
	var supply := SupplyManager.find(get_tree())
	if supply != null and supply.brought_person_on(day - 1):
		return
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

# --- Yerleşimden kaçanlar (KARARLAR 109) ---
## `x`'ten kaçanın gideceği kamp: yerleşimin bölgesinde, önce boş yeri olan, sonra yakın olan. Yoksa null.
static func refuge_for(tree: SceneTree, x: float) -> SurvivorCamp:
	var home := RegionManager.region_at(SettlementBounds.hq_x(tree))
	var best: SurvivorCamp = null
	var best_score := INF
	for n in tree.get_nodes_in_group(GROUP):
		var c := n as SurvivorCamp
		if c == null or (home != null and not home.contains_x(c.global_position.x)):
			continue
		var over := maxi(c.waiting_count() + c.refugee_count() + c.found_count() + 1 - c.max_waiting, 0)
		var score := over * 100000.0 + absf(c.global_position.x - x)
		if score < best_score:
			best = c
			best_score = score
	return best

## Kaçan kişiyi sıraya yazar; ilk sabah (yer varsa) kampta belirir.
func take_in(role: StringName) -> void:
	if role == Const.ROLE_WORKER:
		_refugees.append(role)
	else:
		_refugees.push_front(role)

## Sırada bekleyen (henüz kampta görünmeyen) kaçanlar.
func refugee_count() -> int:
	return _refugees.size()

## Keşifte bulunan kişiyi alır: gündüz ve yer varsa hemen kampta belirir, yoksa sıraya yazılır.
func take_found(role: StringName) -> void:
	_found.append(role)
	if not DayNightManager.is_night():
		_seat_refugees()

## Sırada bekleyen (henüz kampta görünmeyen) bulunmuş kişiler.
func found_count() -> int:
	return _found.size()

## Boş yer oldukça sıradakileri kampa oturtur (önce kaçanlar, sonra bulunanlar); oturanların sayısı.
func _seat_refugees() -> int:
	var n := 0
	while not _refugees.is_empty() and waiting_count() < max_waiting:
		_add_person(_refugees.pop_front(), true)
		n += 1
	while not _found.is_empty() and waiting_count() < max_waiting:
		_add_person(_found.pop_front())
		n += 1
	return n

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "survivor_camp:" + get_camp_id()

func get_save_data() -> Dictionary:
	return {"waiting": waiting_count(), "next": _next, "refugees": _refugees.map(func(r: StringName) -> String: return String(r)),
			"found": _found.map(func(r: StringName) -> String: return String(r)),
			"people": waiting().map(func(s: Survivor) -> Array: return [String(s.role), s.returning])}

func load_save_data(data: Dictionary) -> void:
	_pending_load = false
	for c in _people.get_children():
		_forget(c)
		_people.remove_child(c)
		c.queue_free()
	_next = int(data.get("next", 0))
	var n := clampi(int(data.get("waiting", 0)), 0, max_waiting)
	# Bekleyenler yeni kimlikle kurulur; kimlik sayacı ilerlemeye devam eder.
	# Kademeli kayıptan önceki kayıtta yalnız sayı vardır: hepsi işçi, sıra boş.
	var people: Array = data.get("people", [])
	for i in n:
		var p: Variant = people[i] if i < people.size() else null
		if p is Array and (p as Array).size() == 2:
			_add_person(_role_from(p[0]), bool(p[1]))
		else:
			_add_person(Const.ROLE_WORKER)
	_refugees.clear()
	for r in data.get("refugees", []):
		_refugees.append(_role_from(r))
	# Aşama 4'ten önceki kayıtta alan yok: sıra boş.
	_found.clear()
	for r in data.get("found", []):
		_found.append(_role_from(r))

static func _role_from(value: Variant) -> StringName:
	var r := StringName(String(value))
	return r if UnitManager.ROLES.has(r) and r != Const.ROLE_SOLDIER else Const.ROLE_WORKER

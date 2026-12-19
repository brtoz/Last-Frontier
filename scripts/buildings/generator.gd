class_name Generator
extends Building
## Jeneratör (Aşama 9, A2, GDD 8.2). Her gün doğumunda `data.upkeep` (2 yakıt) harcar; ödenirse o gün
## çalışır (`powered`). Çalışırken:
## - `generator_boost` işaretli atölyelerin üretimi `1 + data.effect_at(level)` kat hızlanır (+%15),
## - "Floodlights" altındaki gece ışıkları ve pencere ışığı yanar.
## Yakıt bitince durur; gün içinde yakıt gelirse (`retry_interval`) bedeli ödeyip yeniden çalışır.
## Tek model (KARARLAR 61 birleştirmesi): yakıt bakımı yalnız burada. `jenerator` araştırması artık
## yalnızca bu binanın inşa şartıdır (etkisi ve bakımı yok), böylece yakıt iki kez harcanmaz.
## Kayıt: `powered` ve son bakım günü.

const GROUP := &"generators"

## Durunca yakıt gelmiş mi diye bakma aralığı (sn).
@export var retry_interval := 1.0

## Bugün çalışıyor mu.
var powered := false
## En son bakım ödenen gün.
var last_upkeep_day := 0

var _retry_left := 0.0
var _loaded := false

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	EventBus.day_started.connect(_on_day_started)
	# Yeni kurulduysa (kayıttan değil) bugünün bakımı hemen ödenir. Ertelenir: kayıttan kurulurken
	# BuildSite, add_child'dan hemen sonra apply_state_data çağırır (_loaded).
	_first_power.call_deferred()
	_apply_visual()

func _first_power() -> void:
	if not _loaded and is_inside_tree():
		_try_power(DayNightManager.day)

func _process(delta: float) -> void:
	if powered:
		return
	_retry_left -= delta
	if _retry_left <= 0.0:
		_retry_left = retry_interval
		_try_power(DayNightManager.day)

func _exit_tree() -> void:
	powered = false
	_notify()

func _on_day_started(day: int) -> void:
	pay_upkeep(day)

## Gün doğumu bakımı: gün başına bir kez. Ödenemezse o gün durur.
func pay_upkeep(day: int) -> void:
	if day <= last_upkeep_day:
		return
	last_upkeep_day = day
	_set_powered(data == null or ResourceManager.spend(data.upkeep))

func _try_power(day: int) -> void:
	if powered or data == null:
		return
	if ResourceManager.spend(data.upkeep):
		last_upkeep_day = maxi(last_upkeep_day, day)
		_set_powered(true)

func _set_powered(value: bool) -> void:
	if value == powered:
		return
	powered = value
	_apply_visual()
	_notify()

func _on_level_changed() -> void:
	_notify()

## Çalışırken atölyelere verilen hız çarpanı.
func boost() -> float:
	return 1.0 + (data.effect_at(level) if data else 0.0)

func _notify() -> void:
	# Atölyeler çarpanı her çalışmada okur; arayüz/okuyanlar için yine de duyurulur.
	TechManager.notify_changed([&"production_speed"])

func _apply_visual() -> void:
	if not is_node_ready():
		return
	var lights := get_node_or_null("Floodlights")
	if lights:
		lights.visible = powered
		for l in lights.get_children():
			if l is NightLight:
				(l as NightLight).max_energy = 1.0 if powered else 0.0
				(l as NightLight).apply_quality()
	var bv := get_node_or_null("BuildingVisual")
	var wl: Variant = bv.get("window_light") if bv else null
	if wl is CanvasItem:
		(wl as CanvasItem).visible = powered

## Çalışan bir jeneratör var mı.
static func is_powered(tree: SceneTree) -> bool:
	if tree == null:
		return false
	for g in tree.get_nodes_in_group(GROUP):
		if g is Generator and not g.is_queued_for_deletion() and g.powered:
			return true
	return false

## Atölyelerin Jeneratör çarpanı (çalışan jeneratör yoksa 1.0; birden çoksa en büyüğü).
static func workshop_mult(tree: SceneTree) -> float:
	var m := 1.0
	if tree == null:
		return m
	for g in tree.get_nodes_in_group(GROUP):
		if g is Generator and not g.is_queued_for_deletion() and g.powered:
			m = maxf(m, (g as Generator).boost())
	return m

# --- Kayıt (BuildSite verisinin "building" alanında) ---
func get_state_data() -> Dictionary:
	return {"powered": powered, "last_upkeep_day": last_upkeep_day}

func apply_state_data(d: Dictionary) -> void:
	_loaded = true
	last_upkeep_day = int(d.get("last_upkeep_day", last_upkeep_day))
	_set_powered(bool(d.get("powered", powered)))
	_apply_visual()

class_name SupplyManager
extends Node
## Telsiz ikmali (KARARLAR 115). Karargâh'ın üstündeki halka gündüz dolar; dolunca ikmal sandığı Karargâh'ın yanına
## gelir (`SupplyDrop`). Basılı tutup yiyecek ödenince metal ve (nüfus sınırının altındaysa, günde en çok
## `people_per_day`) bir işçi bırakır. Geldikten sonra `quick_sec` içinde ödenirse sonraki halka daha kısa sürede
## dolar; `wait_sec` içinde ödenmezse gider ve halka baştan dolar. Gece sayaçlar durur.
## Büyük ikmal (`big_from_day`): stok bedelin `big_stock_mult` katını karşılıyorsa gelir, odun, metal ve yiyecek ister; o gecenin sonuna kadar
## `support_effects` çarpanlarını verir (TechManager çarpan kaynağı). Depolar dolunca harcanacak yer budur.
## Durum sahnedeki bu düğümdedir (Karargâh yüklemede yeniden kurulur); kayıt kimliği `supply`. Eski kayıtta yoktur:
## halka o günün başındaki gibi kurulur.

const GROUP := &"supply_manager"
const CONFIG_PATH := "res://data/economy/supply.tres"

enum State { LOCKED, CHARGING, WAITING }

@export var config: SupplyConfig

var state: State = State.LOCKED
## Halkanın dolan süresi ve bu halkanın toplam süresi (sn).
var _charged := 0.0
var _interval := 0.0
## Bekleyen ikmalin geldiğinden beri geçen süre (sn) ve büyük mü.
var _waited := 0.0
var _big := false
## Kişi getirilen son gün, o gün gelen kişi sayısı ve bir önceki kişi günü (kamp ertesi sabah buna bakar).
var _people_day := 0
var _people_today := 0
## Gece desteğinin alındığı gün (o günün gecesi bitene kadar geçerli).
var _support_day := 0
## Teslim alınan ikmal sayısı.
var deliveries := 0

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	if config == null:
		config = load(CONFIG_PATH) as SupplyConfig if ResourceLoader.exists(CONFIG_PATH) else SupplyConfig.new()
	TechManager.register_source(self)
	EventBus.day_started.connect(_on_day_started)

static func find(tree: SceneTree) -> SupplyManager:
	return tree.get_first_node_in_group(GROUP) as SupplyManager if tree != null else null

func _process(delta: float) -> void:
	tick(delta)

## Sayaçları ilerletir (testler doğrudan çağırır).
func tick(delta: float) -> void:
	if GameState.is_game_over:
		return
	if state == State.LOCKED:
		if _can_unlock():
			_unlock()
		return
	if DayNightManager.is_night():
		return
	if state == State.CHARGING:
		_charged += delta
		if _charged >= _interval:
			_arrive()
	else:
		_waited += delta
		if _waited >= config.wait_sec:
			_leave()

func _can_unlock() -> bool:
	return DayNightManager.day >= config.unlock_day and Headquarters.current_level(get_tree()) > 0

func _unlock() -> void:
	state = State.CHARGING
	_interval = config.interval_sec
	_charged = _interval * config.first_progress

func _arrive() -> void:
	state = State.WAITING
	_waited = 0.0
	_big = DayNightManager.day >= config.big_from_day and not has_support() and ResourceManager.can_afford(_big_stock())
	EventBus.supply_arrived.emit(_big)

## Büyük ikmalin gelmesi için elde bulunması gereken stok: bedelin `big_stock_mult` katı (yukarı yuvarlanır).
func _big_stock() -> Dictionary:
	var out := {}
	var cost_big := Interactable.typed_cost(config.big_cost)
	for type: StringName in cost_big:
		out[type] = ceili(int(cost_big[type]) * maxf(config.big_stock_mult, 1.0))
	return out

func _leave() -> void:
	_restart(config.interval_sec)
	EventBus.supply_left.emit()

func _restart(interval: float) -> void:
	state = State.CHARGING
	_interval = interval
	_charged = 0.0
	_waited = 0.0
	_big = false

# --- Sorgular ---
func is_unlocked() -> bool:
	return state != State.LOCKED

func is_waiting() -> bool:
	return state == State.WAITING

func is_big() -> bool:
	return state == State.WAITING and _big

## Halkanın dolu oranı (0..1); ikmal beklerken kalan bekleme süresinin oranı.
func ring_ratio() -> float:
	match state:
		State.CHARGING:
			return clampf(_charged / maxf(_interval, 0.01), 0.0, 1.0)
		State.WAITING:
			return clampf(1.0 - _waited / maxf(config.wait_sec, 0.01), 0.0, 1.0)
	return 0.0

## Şimdi ödenirse sonraki ikmal öne çekilir mi.
func is_quick() -> bool:
	return state == State.WAITING and _waited <= config.quick_sec

## Bekleyen ikmalin bedeli ({StringName: int}); ikmal yoksa boş.
func cost() -> Dictionary:
	if state != State.WAITING:
		return {}
	return Interactable.typed_cost(config.big_cost if _big else config.cost)

## Bekleyen olağan ikmalin şimdi ödenirse bırakacağı kaynak: depoya sığan kadarı (büyük ikmalde boş). Sığmayan
## tür sözlükte yer almaz (KARARLAR 117).
func reward() -> Dictionary:
	var out := {}
	if state != State.WAITING or _big:
		return out
	var want := Interactable.typed_cost(config.reward)
	for type: StringName in want:
		var room := ResourceManager.free_space(type)
		var n := int(want[type]) if room < 0 else mini(int(want[type]), room)
		if n > 0:
			out[type] = n
	return out

## Bekleyen olağan ikmal şimdi hiçbir şey bırakmaz mı (depo dolu, kişi gelmiyor): ödeme alınmaz, satır önermez.
func is_useless() -> bool:
	return state == State.WAITING and not _big and reward().is_empty() and not brings_person()

## Bekleyen ikmal şimdi ödenirse bir kişi bırakır mı: olağan ikmal, bugünün payı dolmamış, nüfusta yer var.
func brings_person() -> bool:
	if state != State.WAITING or _big:
		return false
	var today := _people_today if _people_day == DayNightManager.day else 0
	return today < config.people_per_day and Settlement.can_accept_survivor() \
			and get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) is UnitManager

## `day` günü ikmalle kişi geldi mi (kamp ertesi sabah yeni kişi almaz).
func brought_person_on(day: int) -> bool:
	return _people_day == day and _people_today > 0

## Büyük ikmalin gece desteği sürüyor mu.
func has_support() -> bool:
	return _support_day > 0 and _support_day == DayNightManager.day

## Gece desteğinin asker hasarına kattığı yüzde (başlık ve bildirim için).
func support_percent() -> int:
	return roundi((float(config.support_effects.get(&"soldier_damage", 1.0)) - 1.0) * 100.0)

## TechManager çarpan kaynağı: gece desteği.
func source_modifier(key: StringName) -> float:
	return float(config.support_effects.get(key, 1.0)) if has_support() else 1.0

# --- Ödeme ---
## Bekleyen ikmali öder ve teslim alır; kişi `x` konumunda belirir. Kaynak yetmiyorsa, ikmal yoksa ya da hiçbir şey
## bırakmayacaksa (`is_useless`) false.
func pay(x: float) -> bool:
	if state != State.WAITING or is_useless() or not ResourceManager.spend(cost()):
		return false
	var big := _big
	var got := {}
	var person := false
	if big:
		_support_day = DayNightManager.day
		TechManager.notify_changed(config.support_effects.keys())
	else:
		person = brings_person()
		var want := reward()
		for type: StringName in want:
			var before := ResourceManager.get_amount(type)
			ResourceManager.add(type, int(want[type]))
			got[type] = ResourceManager.get_amount(type) - before
		if person:
			_add_person(x)
	deliveries += 1
	_restart(config.interval_sec * (config.quick_interval_mult if is_quick() else 1.0))
	EventBus.supply_delivered.emit(got, person, big)
	SaveManager.request_autosave()
	return true

func _add_person(x: float) -> void:
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	if _people_day != DayNightManager.day:
		_people_day = DayNightManager.day
		_people_today = 0
	_people_today += 1
	var u := um.spawn_unit(Const.ROLE_WORKER, Vector2(x, 0.0))
	EventBus.survivor_rescued.emit(u)
	# Keşifte bulunan kişiyle aynı işaret (KARARLAR 114): katılan kişinin üstünde rol simgesi ve "+1".
	GainMarker.show_person(u)

func _on_day_started(_day: int) -> void:
	# Dün alınan gece desteği bitti.
	if _support_day > 0 and not has_support():
		_support_day = 0
		TechManager.notify_changed(config.support_effects.keys())

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "supply"

func get_save_data() -> Dictionary:
	return {"state": int(state), "charged": _charged, "interval": _interval, "waited": _waited, "big": _big,
			"people_day": _people_day, "people_today": _people_today, "support_day": _support_day, "deliveries": deliveries}

func load_save_data(data: Dictionary) -> void:
	state = clampi(int(data.get("state", State.LOCKED)), State.LOCKED, State.WAITING) as State
	_interval = maxf(float(data.get("interval", config.interval_sec)), 1.0)
	_charged = clampf(float(data.get("charged", 0.0)), 0.0, _interval)
	_waited = maxf(float(data.get("waited", 0.0)), 0.0)
	_big = bool(data.get("big", false))
	_people_day = int(data.get("people_day", 0))
	_people_today = int(data.get("people_today", 0))
	_support_day = int(data.get("support_day", 0))
	deliveries = int(data.get("deliveries", 0))
	TechManager.notify_changed(config.support_effects.keys())

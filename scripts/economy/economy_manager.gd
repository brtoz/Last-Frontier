class_name EconomyManager
extends Node
## Ekonomi yöneticisi (I). Sahne: scenes/systems/economy_manager.tscn.
## - Depo kapasitesi: temel kapasite + tamamlanmış Depo sayısı × artış (+ A2 kapasite binaları, ör. İlaç
##   Deposu: `BuildingData.capacity_bonus`) → ResourceManager.set_capacity.
##   Depo kurulunca/yıkılınca (ve kayıt yüklenince) yeniden hesaplanır.
## - Yiyecek (KARARLAR #19): gün doğumunda (gün 1 hariç) kişi başı yiyecek harcar,
##   yetmezse yetebildiği kadar; EventBus.food_distributed(doyan, aç_kalan) yayar.
## `economy_manager` ve `saveable` gruplarında.

const GROUP := &"economy_manager"
const DEFAULT_CONFIG := preload("res://data/economy/economy.tres")

@export var config: EconomyConfig

## En son yiyecek dağıtılan gün. Gün 1'de dağıtım yok; aynı gün iki kez dağıtılmaz
## (kayıt yüklenince DayNightManager day_started'ı yeniden yayar).
var last_fed_day := 1
var _capacity_dirty := true

func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(Const.GROUP_SAVEABLE)
	if config == null:
		config = DEFAULT_CONFIG
	EventBus.day_started.connect(_on_day_started)
	EventBus.tech_modifier_changed.connect(_on_tech_modifier_changed)
	apply_capacity()

func _process(_delta: float) -> void:
	if _capacity_dirty:
		apply_capacity()

func _exit_tree() -> void:
	# Yönetici yokken kapasite sınırsız (testler ve sahne değişimi için).
	for type in Const.ALL_RESOURCES:
		ResourceManager.set_capacity(type, -1)

# --- Depo kapasitesi ---
## Depo kurulunca/yıkılınca çağrılır; kapasite sonraki karede yeniden hesaplanır.
func mark_capacity_dirty() -> void:
	_capacity_dirty = true

func apply_capacity() -> void:
	_capacity_dirty = false
	if not is_inside_tree():
		return
	# Depo seviyeleri ve "storage_capacity" teknolojisi (N) dahil.
	var units := Storage.total_capacity_units(get_tree())
	var mult := TechManager.modifier(&"storage_capacity")
	for type in Const.ALL_RESOURCES:
		var cap := config.capacity_for_units(type, units, mult)
		# A2: kapasite binaları (İlaç Deposu) aynı modelle ekler.
		if cap >= 0:
			cap += roundi(CapacityBuilding.total_bonus(get_tree(), type) * mult)
		if cap != ResourceManager.get_capacity(type):
			ResourceManager.set_capacity(type, cap)

func _on_tech_modifier_changed(key: StringName, _value: float) -> void:
	if key == &"storage_capacity":
		mark_capacity_dirty()

# --- Yiyecek ---
func _on_day_started(day: int) -> void:
	# Ertelenir: kayıt yüklemesinde last_fed_day önce kurulsun.
	feed.call_deferred(day)

## Nüfus: UnitManager'daki canlı birlikler (oyuncu dahil değil).
func population() -> int:
	if not is_inside_tree():
		return 0
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um == null or not um.has_method("get_units"):
		return 0
	return (um.get_units() as Array).size()

## O günün yiyeceğini dağıtır. Gün daha önce dağıtıldıysa (veya gün 1) bir şey yapmaz.
func feed(day: int) -> void:
	if day <= last_fed_day:
		return
	last_fed_day = day
	var pop := population()
	var per := maxi(config.food_per_person, 0)
	var fed := pop
	if per > 0:
		fed = mini(pop, ResourceManager.get_amount(Const.RES_FOOD) / per)
		if fed > 0:
			ResourceManager.spend({Const.RES_FOOD: fed * per})
	EventBus.food_distributed.emit(fed, pop - fed)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "economy"

func get_save_data() -> Dictionary:
	return {"last_fed_day": last_fed_day}

func load_save_data(data: Dictionary) -> void:
	last_fed_day = int(data.get("last_fed_day", last_fed_day))
	mark_capacity_dirty()

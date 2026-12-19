class_name PlayerBag
extends Node
## Oyuncunun taşıma çantası (GDD 5.3, KARARLAR 59). Oyuncu sahnesinde "Bag" adlı çocuk.
## Haritadan toplanan kaynaklar (ResourcePickup) stoğa değil buraya girer. Oyuncu yerleşim alanına
## (duvarların içi: |x - settlement_x| <= settlement_half_width) girince çanta depoya boşalır
## (`ResourceManager.add`, `EventBus.bag_deposited`). Depoya sığmayan kısım çantada kalır ve oyuncu
## yerleşimdeyken yer açıldıkça aktarılır.
## Kapasite: `base_capacity` + `Equipment.bonus(&"bag_capacity")` (Büyük Çanta) birim.
## Görev, depo (cache) ve hikâye ödülleri çantayı atlar (doğrudan ResourceManager.add).

const NODE_NAME := "Bag"

## Ekipmansız kapasite (birim).
@export var base_capacity := 20
## Yerleşim merkezi (MIMARI: x = 0).
@export var settlement_x := 0.0
## Duvar inşa noktası bulunamazsa kullanılan yarı genişlik. Normalde sınır, sahnedeki duvar inşa
## noktalarının (building_data.id == "wall") en sol ve en sağ x'idir (duvarlar simetrik olmayabilir).
@export var settlement_half_width := 350.0
## Yerleşimdeyken depoya aktarma denetim aralığı (sn).
@export var deposit_interval := 0.25

var contents: Dictionary = {}   # StringName -> int
var _deposit_wait := 0.0
var _last_capacity := -1

static func of(node: Node) -> PlayerBag:
	return node.get_node_or_null(NODE_NAME) as PlayerBag if node != null else null

func _ready() -> void:
	_last_capacity = capacity()
	EventBus.equipment_found.connect(func(_id: StringName) -> void: _check_capacity())

func capacity() -> int:
	return maxi(base_capacity + int(Equipment.bonus(&"bag_capacity")), 0)

func total() -> int:
	var n := 0
	for k in contents:
		n += int(contents[k])
	return n

func free_space() -> int:
	return maxi(capacity() - total(), 0)

func is_full() -> bool:
	return free_space() <= 0

func is_empty() -> bool:
	return total() <= 0

func get_amount(type: StringName) -> int:
	return int(contents.get(type, 0))

func get_all() -> Dictionary:
	return contents.duplicate()

## Sığdığı kadarını ekler; eklenen miktarı döner.
func add(type: StringName, amount: int) -> int:
	var n := mini(amount, free_space())
	if n <= 0:
		return 0
	contents[type] = get_amount(type) + n
	_changed()
	return n

## x konumu yerleşim alanında mı (duvarların içi).
func is_in_settlement(x: float) -> bool:
	var b := settlement_bounds()
	return x >= b.x and x <= b.y

## Yerleşim alanı (sol x, sağ x): duvar inşa noktalarından; yoksa settlement_x ± settlement_half_width.
func settlement_bounds() -> Vector2:
	var lo := INF
	var hi := -INF
	if is_inside_tree():
		for site in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
			var d: Variant = site.get(&"building_data")
			if d != null and String(d.get(&"id")) == "wall" and site is Node2D:
				var sx: float = (site as Node2D).global_position.x
				lo = minf(lo, sx)
				hi = maxf(hi, sx)
	if lo == INF or is_equal_approx(lo, hi):
		return Vector2(settlement_x - settlement_half_width, settlement_x + settlement_half_width)
	return Vector2(lo, hi)

## Çantayı depoya aktarır (sığdığı kadar). Aktarılanları döner; boşsa bag_deposited yayılmaz.
func deposit() -> Dictionary:
	var moved: Dictionary = {}
	for k in contents.keys():
		var type := StringName(k)
		var have := get_amount(type)
		if have <= 0:
			contents.erase(k)
			continue
		var space := ResourceManager.free_space(type)
		var n := have if space < 0 else mini(have, space)
		if n <= 0:
			continue
		var before := ResourceManager.get_amount(type)
		ResourceManager.add(type, n)
		n = ResourceManager.get_amount(type) - before
		if n <= 0:
			continue
		moved[type] = n
		if have - n > 0:
			contents[type] = have - n
		else:
			contents.erase(k)
	if not moved.is_empty():
		EventBus.bag_deposited.emit(moved)
		_changed()
	return moved

## Oyuncu her fizik adımında çağırır: yerleşimdeyse aralıkla depoya aktarır.
func tick(delta: float, x: float) -> void:
	_check_capacity()
	if is_empty() or not is_in_settlement(x):
		_deposit_wait = 0.0
		return
	_deposit_wait -= delta
	if _deposit_wait > 0.0:
		return
	_deposit_wait = deposit_interval
	deposit()

func clear() -> void:
	contents.clear()
	_changed()

func _check_capacity() -> void:
	var c := capacity()
	if c != _last_capacity:
		_last_capacity = c
		_changed()

func _changed() -> void:
	EventBus.bag_changed.emit(contents.duplicate(), capacity())

# --- Kayıt (oyuncunun kayıt verisinin "bag" alanı) ---
func to_save() -> Dictionary:
	var out := {}
	for k in contents:
		if int(contents[k]) > 0:
			out[String(k)] = int(contents[k])
	return out

## Eski kayıtta alan yoksa çanta boş başlar. Bilinmeyen türler atılır.
func from_save(data: Variant) -> void:
	contents.clear()
	if data is Dictionary:
		for k in data:
			var type := StringName(String(k))
			var n := int(data[k])
			if n > 0 and Const.ALL_RESOURCES.has(type):
				contents[type] = n
	_changed()

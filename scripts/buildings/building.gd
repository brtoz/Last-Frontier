class_name Building
extends StaticBody2D
## Tamamlanmış binaların temeli. "HealthComponent" adlı alt düğüm taşır.
## Can sıfırlanınca EventBus.building_destroyed yayar ve kendini siler.
## Kayıt: binalar çalışma anında oluşur; durumlarını kendi inşa noktaları (BuildSite) kaydeder.
##
## Seviye (GDD 8.3, N): `level` 1'den başlar; `data.levels` seviye verisidir. Yükseltmeyi BuildSite
## yapar ve `set_level()` çağırır. Azami can = `data.max_health` × seviye can çarpanı ×
## `TechManager.modifier(data.health_modifier_key)`; çarpan değişince can oranı korunur.

signal destroyed(building: Building)
signal level_changed(building: Building, level: int)

var data: BuildingData
## Binayı kuran inşa noktası (yoksa null).
var site: Node = null
## Bina seviyesi (1 = temel).
var level := 1

@onready var health: HealthComponent = HealthComponent.of(self)

## GDD 10 (mekanik savunmalar): > 0 ise ve "Mekanik Savunmalar" araştırıldıysa (çarpan `wall_thorns`),
## binaya vuran zombi her vuruşta bu kadar hasar alır (dikenli tel).
@export var thorn_damage := 0.0

func _ready() -> void:
	add_to_group(Const.GROUP_BUILDINGS)
	health.died.connect(_on_died)
	health.damaged.connect(_on_damaged_thorns)
	health.damaged.connect(_on_attacked)
	EventBus.tech_modifier_changed.connect(_on_tech_modifier_changed)

## Ağaca eklenmeden ÖNCE çağrılır; HealthComponent _ready'de canı doldurur.
func setup(p_data: BuildingData, p_site: Node, p_level := 1) -> void:
	data = p_data
	site = p_site
	level = clampi(p_level, 1, p_data.max_level() if p_data else 1)
	var hc := HealthComponent.of(self)
	if hc and p_data:
		hc.max_health = compute_max_health()

## Seviye ve teknolojiyle azami can.
func compute_max_health() -> float:
	if data == null:
		return 100.0
	return data.max_health * data.level_mult(level, &"health_mult") * TechManager.modifier(data.health_modifier_key)

## Bu seviyenin çarpanı ("production_mult", "capacity_mult", "range_mult", "health_mult").
func level_mult(field: StringName) -> float:
	return 1.0 if data == null else data.level_mult(level, field)

func can_upgrade() -> bool:
	return data != null and level < data.max_level()

## Seviyeyi değiştirir (BuildSite çağırır); can oranı korunur. Alt sınıflar `_on_level_changed` yazar.
func set_level(value: int) -> void:
	if data == null:
		return
	value = clampi(value, 1, data.max_level())
	if value == level:
		return
	level = value
	refresh_max_health()
	_on_level_changed()
	level_changed.emit(self, level)

func _on_level_changed() -> void:
	pass

## Azami canı yeniden hesaplar; mevcut can oranı korunur.
func refresh_max_health() -> void:
	var hc := HealthComponent.of(self)
	if hc == null or hc.is_dead:
		return
	var new_max := compute_max_health()
	if is_equal_approx(new_max, hc.max_health):
		return
	var ratio := hc.health / hc.max_health if hc.max_health > 0.0 else 1.0
	hc.max_health = new_max
	hc.set_health(new_max * ratio)

func _on_tech_modifier_changed(key: StringName, _value: float) -> void:
	if data != null and key == data.health_modifier_key:
		refresh_max_health()

func _on_died() -> void:
	EventBus.building_destroyed.emit(self)
	destroyed.emit(self)
	queue_free()

## Bu kimlikte (BuildingData.id) yıkılmamış bir bina var mı.
static func exists(tree: SceneTree, id: String) -> bool:
	return count_of(tree, id) > 0

## Bu kimlikteki yıkılmamış bina sayısı.
static func count_of(tree: SceneTree, id: String) -> int:
	var n := 0
	for b in tree.get_nodes_in_group(Const.GROUP_BUILDINGS):
		if b is Building and not b.is_queued_for_deletion() and b.data != null and b.data.id == id:
			n += 1
	return n

## Dikenli tel: araştırma `wall_thorns` çarpanını 1'in üstüne çıkarınca saldırana hasar döner.
func _on_attacked(_amount: float, source: Node) -> void:
	if source is Zombie:
		EventBus.building_attacked.emit(self)

func _on_damaged_thorns(_amount: float, source: Node) -> void:
	if thorn_damage <= 0.0 or source == null or not is_instance_valid(source):
		return
	var k := TechManager.modifier(&"wall_thorns") - 1.0
	if k <= 0.0:
		return
	var hc := HealthComponent.of(source)
	if hc != null and hc.health > 0.0:
		hc.take_damage(thorn_damage * k, self)

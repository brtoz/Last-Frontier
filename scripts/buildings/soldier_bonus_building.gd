class_name SoldierBonusBuilding
extends Building
## Ayakta durdukça asker hasarını artıran bina (Kışla, Mühimmat Atölyesi). Bonus `data.effect_at(level)`
## (0.10 = +%10). Uygulama yöntemi `TechManager.add` DEĞİL; tek bir kalıcı çarpan kaynağı
## (`TechManager.register_source`) `soldier_damage` anahtarına çarpanı katar. Araştırma kaydı yüklenince
## `TechManager.clear()` yalnız araştırma çarpanlarını sildiği için bonus kaybolmaz; değer her okumada sahnedeki
## binalardan hesaplanır. Aynı binadan birden çok varsa en yükseği sayılır, farklı binalar çarpılır.
## Bina kurulunca/yıkılınca/seviye değişince `TechManager.notify_changed` askerlere duyurur.

const BONUS_GROUP := &"soldier_bonus_buildings"
const DAMAGE_KEY := &"soldier_damage"

## TechManager çarpan kaynağı (tek örnek, uygulama boyunca yaşar).
class DamageSource extends RefCounted:
	func source_modifier(key: StringName) -> float:
		if key != SoldierBonusBuilding.DAMAGE_KEY:
			return 1.0
		return SoldierBonusBuilding.damage_mult(Engine.get_main_loop() as SceneTree)

static var _source: DamageSource = null

## Kaynağı bir kez kaydeder (bina sahneye girince ve testlerde).
static func ensure_source() -> void:
	if _source == null:
		_source = DamageSource.new()
		TechManager.register_source(_source)

func _ready() -> void:
	super._ready()
	add_to_group(BONUS_GROUP)
	ensure_source()
	_notify()

func _exit_tree() -> void:
	# Grup üyeliği çıkıştan sonra düşer: duyuru ertelenir.
	TechManager.notify_changed.call_deferred([DAMAGE_KEY])

func _on_level_changed() -> void:
	_notify()

func _notify() -> void:
	TechManager.notify_changed([DAMAGE_KEY])

## Sahnedeki binaların asker hasarına toplam çarpanı (bina yoksa 1.0).
static func damage_mult(tree: SceneTree) -> float:
	var best := {}
	if tree == null:
		return 1.0
	for n in tree.get_nodes_in_group(BONUS_GROUP):
		var b := n as SoldierBonusBuilding
		if b != null and b.is_inside_tree() and not b.is_queued_for_deletion() and b.data != null and not b.health.is_dead:
			best[b.data.id] = maxf(float(best.get(b.data.id, 0.0)), b.data.effect_at(b.level))
	var m := 1.0
	for id: String in best:
		m *= 1.0 + float(best[id])
	return m

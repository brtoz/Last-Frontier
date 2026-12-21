class_name Barracks
extends Building
## Kışla (Aşama 9, A2, GDD 8.2).
## - İlk askerden sonrakiler yalnız Kışla kuruluyken yetişir (ilkine Karargâh yeter): `UnitManager.can_change_role` bunu
##   `Barracks.soldier_training_allowed(tree)` ile sorar. Kışla inşa noktası olmayan sahnelerde (birim
##   testleri, bench) şart yoktur. Var olan askerler Kışla yokken de kalır (eski kayıtlar dahil).
## - Askerlere hasar bonusu: `data.effect_at(level)` (+%10, seviye 2'de +%20). Uygulama yöntemi:
##   `TechManager.add` DEĞİL; tek bir kalıcı çarpan kaynağı (`TechManager.register_source`) `soldier_damage`
##   anahtarına `1 + bonus` katar. Araştırma kaydı yüklenince `TechManager.clear()` yalnız araştırma
##   çarpanlarını sildiği için bonus kaybolmaz; değer her okumada sahnedeki Kışla'dan hesaplanır.
##   Kışla kurulunca/yıkılınca/seviye değişince `TechManager.notify_changed` askerlere duyurur.

const GROUP := &"barracks"
const BUILDING_ID := &"barracks"
const DAMAGE_KEY := &"soldier_damage"

## TechManager çarpan kaynağı (tek örnek, uygulama boyunca yaşar).
class DamageSource extends RefCounted:
	func source_modifier(key: StringName) -> float:
		if key != Barracks.DAMAGE_KEY:
			return 1.0
		return 1.0 + Barracks.damage_bonus(Engine.get_main_loop() as SceneTree)

static var _source: DamageSource = null

## Kaynağı bir kez kaydeder (Kışla sahneye girince ve testlerde).
static func ensure_source() -> void:
	if _source == null:
		_source = DamageSource.new()
		TechManager.register_source(_source)

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	ensure_source()
	_notify()

func _exit_tree() -> void:
	# Grup üyeliği çıkıştan sonra düşer: duyuru ertelenir.
	TechManager.notify_changed.call_deferred([DAMAGE_KEY])

func _on_level_changed() -> void:
	_notify()

func _notify() -> void:
	TechManager.notify_changed([DAMAGE_KEY])

## Sahnedeki Kışla'nın asker hasar bonusu (0.10 = +%10; Kışla yoksa 0; birden çoksa en büyüğü).
static func damage_bonus(tree: SceneTree) -> float:
	var best := 0.0
	if tree == null:
		return best
	for b in tree.get_nodes_in_group(GROUP):
		if b is Barracks and b.is_inside_tree() and not b.is_queued_for_deletion() and b.data != null \
				and not b.health.is_dead:
			best = maxf(best, b.data.effect_at(b.level))
	return best

## İşçi askere çevrilebilir mi: Kışla kurulu ya da sahnede Kışla inşa noktası yok.
static func soldier_training_allowed(tree: SceneTree) -> bool:
	if tree == null:
		return true
	for b in tree.get_nodes_in_group(GROUP):
		if b is Barracks and not b.is_queued_for_deletion():
			return true
	for s in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var d: Variant = s.get("building_data")
		if d is BuildingData and StringName((d as BuildingData).id) == BUILDING_ID:
			return false
	return true

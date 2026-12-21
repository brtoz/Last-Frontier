class_name SettlementBounds
extends RefCounted
## Yerleşimin tek ortak sınır tanımı (Aşama 1a). "Duvarın içi / dışı" isteyen her sistem buraya sorar:
## askerlerin savunma hattı, çantanın boşalması, birliklerin dışarıdaki hızı ve akşam dönüşü, dalganın
## doğduğu yer, bot ölçümü.
## Bir yanın sınırı (-1 sol, +1 sağ) sırayla:
##   1. o yandaki kurulu en dış duvar,
##   2. duvar yoksa açılmış en yakın duvar inşa noktası,
##   3. o da yoksa Karargâh'ın x'i ± `SettlementConfig.bounds_fallback` (Karargâh da yoksa merkez x = 0).

const WALL_ID := "wall"
const HQ_ID := "headquarters"
## Yanların ayrıldığı yerleşim merkezi (MIMARI: x = 0).
const CENTER_X := 0.0

## Sonuç fizik adımı boyunca saklanır (her birlik her karede sorar). Bina ya da nokta sayısı değişince ve
## `invalidate()` çağrılınca yeniden hesaplanır.
static var _frame := -1
static var _count := -1
static var _cached := Vector2.ZERO
static var _hq_x := CENTER_X
## Kurulu Karargâh. Tipsiz: silinmiş olabilir.
static var _hq: Variant = null

static func invalidate() -> void:
	_frame = -1

## Sınırın sol (x) ve sağ (y) ucu.
static func edges(tree: SceneTree) -> Vector2:
	_update(tree)
	return _cached

## Karargâh noktasının x'i (kurulu olsun olmasın; nokta yoksa merkez). Köylüler yükü buraya getirir.
static func hq_x(tree: SceneTree) -> float:
	_update(tree)
	return _hq_x

## Kurulu Karargâh; kurulmamış ya da yıkılmışsa null.
static func headquarters(tree: SceneTree) -> Building:
	_update(tree)
	if not is_instance_valid(_hq) or (_hq as Building).is_queued_for_deletion():
		return null
	return _hq

static func _find_hq(tree: SceneTree) -> Building:
	for n in tree.get_nodes_in_group(Const.GROUP_BUILDINGS):
		var b := n as Building
		if b != null and not b.is_queued_for_deletion() and b.data != null and b.data.id == HQ_ID:
			return b
	return null

static func _update(tree: SceneTree) -> void:
	var frame := Engine.get_physics_frames()
	var count := tree.get_node_count_in_group(Const.GROUP_BUILDINGS) * 1000 + tree.get_node_count_in_group(Const.GROUP_BUILD_SITES)
	if frame != _frame or count != _count:
		_hq_x = _find_hq_x(tree)
		_hq = _find_hq(tree)
		_cached = Vector2(_compute(tree, -1.0), _compute(tree, 1.0))
		_frame = frame
		_count = count

static func _find_hq_x(tree: SceneTree) -> float:
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s != null and not s.is_queued_for_deletion() and s.building_data != null and s.building_data.id == HQ_ID:
			return s.global_position.x
	return CENTER_X

## Bir yanın sınırı (side: -1 sol, +1 sağ).
static func edge_x(tree: SceneTree, side: float) -> float:
	var e := edges(tree)
	return e.x if side < 0.0 else e.y

## x sınırın içinde mi (sınır dahil; `margin` px dışa pay).
static func contains(tree: SceneTree, x: float, margin := 0.0) -> bool:
	var e := edges(tree)
	return x >= e.x - margin and x <= e.y + margin

static func _compute(tree: SceneTree, side: float) -> float:
	var best := NAN
	for n in tree.get_nodes_in_group(Const.GROUP_BUILDINGS):
		var b := n as Building
		if b == null or b.is_queued_for_deletion() or b.data == null or b.data.id != WALL_ID:
			continue
		var x := b.global_position.x
		if signf(x - CENTER_X) == side and (is_nan(best) or (x - best) * side > 0.0):
			best = x
	if not is_nan(best):
		return best
	for n in tree.get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null or s.is_queued_for_deletion() or s.building_data == null:
			continue
		var x := s.global_position.x
		if s.building_data.id == WALL_ID and s.revealed and signf(x - CENTER_X) == side \
				and (is_nan(best) or (x - best) * side < 0.0):
			best = x
	return _hq_x + side * Settlement.config.bounds_fallback if is_nan(best) else best

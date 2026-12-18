class_name TargetIndex
## Hedef arama önbelleği (T, GDD 17.6). `Targeting.nearest_in_groups`'un yatay (horizontal_only) sürümüyle
## aynı sonucu verir, ama grup taramasını her fizik karesinde grup başına BİR kez yapar:
## grubun düğümleri ve x konumları kare başında bir diziye alınır, sonraki aramalar yalnızca bu
## sayı dizisini tarar (her adayda `is_alive` ve düğüm erişimi yerine).
##
## Davranış: aday sırası grup sırasıyla aynıdır (eşit uzaklıkta ilk bulunan kazanır). Kare içinde ölen
## aday, en iyi aday olacağı anda `Targeting.is_alive` ile yeniden denetlenip atlanır. Fark yalnızca:
## konumlar karenin ilk aramasındaki değerdir (bir fizik adımı kadar eski olabilir) ve kare içinde
## gruba yeni katılan düğüm sonraki karede görünür.
##
## `enabled = false` iken doğrudan `Targeting.nearest_in_groups` kullanılır (karşılaştırma ve test için).

static var enabled := true
## Önbelleğin ait olduğu kare: fizik ve işlem kare sayaçları birlikte (biri değişince önbellek geçersiz).
static var _stamp := Vector2i(-1, -1)
## Grup → [düğümler (Array), x'ler (PackedFloat64Array)]
static var _groups := {}

## `Targeting.nearest_in_groups(tree, groups, from, max_distance, true, exclude)` ile aynı.
static func nearest_in_groups(tree: SceneTree, groups: Array[StringName], from: Vector2,
		max_distance := INF, exclude: Node = null) -> Node2D:
	if not enabled:
		return Targeting.nearest_in_groups(tree, groups, from, max_distance, true, exclude)
	var best: Node2D = null
	var best_dist := INF
	var fx := from.x
	for group in groups:
		var snap := _snapshot(tree, group)
		var nodes: Array = snap[0]
		var xs: PackedFloat64Array = snap[1]
		for i in xs.size():
			var d := absf(xs[i] - fx)
			if d > max_distance or d >= best_dist:
				continue
			var n: Node2D = nodes[i]
			if n == exclude or not Targeting.is_alive(n):
				continue
			best = n
			best_dist = d
	return best

## Önbelleği hemen geçersiz kılar (test veya aynı karede toplu konum değişikliği sonrası).
static func invalidate() -> void:
	_stamp = Vector2i(-1, -1)
	_groups.clear()

## Grubun bu kareye ait anlık görüntüsü (yoksa oluşturur).
static func _snapshot(tree: SceneTree, group: StringName) -> Array:
	var stamp := Vector2i(Engine.get_physics_frames(), Engine.get_process_frames())
	if stamp != _stamp:
		_stamp = stamp
		_groups.clear()
	var snap: Variant = _groups.get(group)
	if snap != null:
		return snap
	var nodes: Array = []
	var xs := PackedFloat64Array()
	for node in tree.get_nodes_in_group(group):
		var n := node as Node2D
		if n == null or not Targeting.is_alive(n):
			continue
		nodes.append(n)
		xs.append(n.global_position.x)
	var out := [nodes, xs]
	_groups[group] = out
	return out

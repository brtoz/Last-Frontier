class_name Targeting
## Hedef bulma yardımcıları (durumsuz, statik). Zombiler ve askerler ortak kullanır.
##
## Örnek (asker):
##   var z := Targeting.nearest_in_groups(get_tree(), [Const.GROUP_ZOMBIES], global_position, 200.0)
##   if z: $AttackComponent.try_attack(z)

## Düğüm geçerli, ağaçta, HealthComponent'i ölü değil ve hedef alınabilirse (sığınmamışsa) true.
## Parametre bilerek tipsiz: silinmiş (freed) bir nesne tipli parametreye verilince betik hatası olur.
static func is_alive(node: Variant) -> bool:
	if node == null or not is_instance_valid(node) or not node is Node or not node.is_inside_tree():
		return false
	if node.is_queued_for_deletion():
		return false
	var hc := HealthComponent.of(node)
	return hc != null and not hc.is_dead and not hc.untargetable

## `from` noktasından `node`'a uzaklık. horizontal_only: yalnızca x farkı.
static func distance(from: Vector2, node: Node2D, horizontal_only := true) -> float:
	if horizontal_only:
		return absf(node.global_position.x - from.x)
	return from.distance_to(node.global_position)

## Verilen gruplardaki canlı Node2D'lerden `max_distance` içindeki en yakınını verir; yoksa null.
## `exclude`: dikkate alınmayacak düğüm (genelde aramayı yapanın kendisi).
static func nearest_in_groups(tree: SceneTree, groups: Array[StringName], from: Vector2,
		max_distance := INF, horizontal_only := true, exclude: Node = null) -> Node2D:
	var best: Node2D = null
	var best_dist := INF
	for group in groups:
		for node in tree.get_nodes_in_group(group):
			var n := node as Node2D
			if n == null or n == exclude or not is_alive(n):
				continue
			var d := distance(from, n, horizontal_only)
			if d <= max_distance and d < best_dist:
				best = n
				best_dist = d
	return best

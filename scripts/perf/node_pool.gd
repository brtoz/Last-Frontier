class_name NodePool
extends Node2D
## Nesne havuzu (T, GDD 17.6): sık doğup kaybolan kısa ömürlü düğümler (mermi, asit topu, efekt)
## her seferinde oluşturulup silinmek yerine yeniden kullanılır.
##
## Havuz düğümü sahnenin köküne eklenir (konumu orijin), boştaki düğümler onun gizli ve işlemi kapalı
## çocukları olarak bekler; yeniden ebeveyn değiştirme yoktur. Havuz sahneyle birlikte silinir.
##
## Kullanım (ör. S'nin efektleri):
##   var pool := NodePool.get_pool(self, &"blood", func() -> Node: return BLOOD_SCENE.instantiate())
##   var fx := pool.acquire() as Node2D
##   fx.global_position = p
##   ... iş bitince: NodePool.release_or_free(fx)   # havuzdan değilse queue_free
## Düğüm `pool_reset()` yazarsa her `acquire`'da çağrılır (alanları ilk hâline döndürmek için).

## Havuzda bekleyen en çok düğüm; fazlası serbest bırakılınca silinir.
@export var max_size := 64

## Yeni düğüm üreten işlev (Callable → Node).
var factory: Callable
## Şimdiye dek üretilen düğüm sayısı (test ve ölçüm için).
var created := 0
var _idle: Array[Node] = []

## Sahnedeki `key` havuzunu verir; yoksa oluşturur. `owner_node` ağaçta olmalı.
static func get_pool(owner_node: Node, key: StringName, p_factory: Callable, p_max_size := 64) -> NodePool:
	var tree := owner_node.get_tree()
	var host: Node = tree.current_scene if tree.current_scene != null else tree.root
	var pool_name := "Pool_%s" % key
	var p := host.get_node_or_null(NodePath(pool_name)) as NodePool
	if p == null:
		p = NodePool.new()
		p.name = pool_name
		p.factory = p_factory
		p.max_size = p_max_size
		host.add_child(p)
	return p

## Düğüm havuzdan geldiyse geri verir, değilse siler.
static func release_or_free(n: Node) -> void:
	var p := n.get_parent() as NodePool
	if p != null:
		p.release(n)
	else:
		n.queue_free()

## Boştaki düğümlerden birini (yoksa yenisini) etkin hâle getirip verir.
func acquire() -> Node:
	var n: Node = null
	while n == null and not _idle.is_empty():
		var c: Node = _idle.pop_back()
		if is_instance_valid(c) and not c.is_queued_for_deletion():
			n = c
	if n == null:
		n = factory.call() as Node
		created += 1
		add_child(n)
	_set_active(n, true)
	if n.has_method(&"pool_reset"):
		n.call(&"pool_reset")
	return n

## Düğümü havuza geri koyar (gizler, işlemini kapatır). Havuz doluysa siler.
func release(n: Node) -> void:
	if n == null or n.get_parent() != self or _idle.has(n):
		return
	if _idle.size() >= max_size:
		n.queue_free()
		return
	_set_active(n, false)
	_idle.append(n)

func idle_count() -> int:
	return _idle.size()

func _set_active(n: Node, on: bool) -> void:
	n.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if n is CanvasItem:
		(n as CanvasItem).visible = on

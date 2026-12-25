class_name Region
extends Node2D
## Dünyanın yatay bir dilimi (GDD 3). Düğüm konumu bölgenin sol kenarıdır (x), zemin y = 0.
## İçerik kapsayıcıları (H doldurur): Background, Pickups, Survivors, Obstacles, Caches, Encounters.
## Uzaktayken RegionManager bölgeyi devre dışı bırakır ve gizler (GDD 17.6); yerleşime ait
## genel düğümler (Units, Enemies, Buildings) bölgelerin içinde değildir, etkilenmez.

@export var id: StringName = &""
@export var display_name := ""
## Bölgenin genişliği (piksel). Sınırlar: [position.x, position.x + width].
@export var width := 2000.0
## Oyun başında açık mı? Kilitli bölgeler bir engel (Obstacles) temizlenince açılır.
@export var unlocked_by_default := true

## Uzaklaşınca (false) ve yaklaşınca (true): ortam çizimi dokularını bununla bırakır ve geri alır.
signal active_changed(value: bool)

var is_unlocked := true
var is_active := true
## Bölge etkinken uzak içerik parçalarını da uyutmak için taranan kapsayıcılar (B3, GDD 17.6).
const CHUNK_CONTAINERS: Array[StringName] = [&"Pickups", &"Survivors", &"Obstacles", &"Caches", &"Encounters", &"StoryMarkers", &"Secrets"]
const META_SLEEP := &"_region_sleep_mode"

func _ready() -> void:
	add_to_group(Const.GROUP_REGIONS)
	is_unlocked = unlocked_by_default

func x_min() -> float:
	return global_position.x

func x_max() -> float:
	return global_position.x + width

func contains_x(x: float) -> bool:
	return x >= x_min() and x < x_max()

func center_x() -> float:
	return global_position.x + width * 0.5

## Uzak bölgeyi işlemeden ve çizimden çıkarır. Çarpışma nesneleri de fizikten çıkar
## (CollisionObject2D.disable_mode varsayılanı REMOVE).
func set_active(value: bool) -> void:
	if is_active == value:
		return
	is_active = value
	process_mode = Node.PROCESS_MODE_INHERIT if value else Node.PROCESS_MODE_DISABLED
	visible = value
	active_changed.emit(value)

## Etkin bölgede, odaktan `margin` pikselden uzak içerik parçalarının (kapsayıcıların doğrudan
## çocukları: karşılaşma noktası, pickup, sandık, engel...) işlemini durdurur, yakındakileri uyandırır.
## Düğümler ağaçta kalır (kayıt değişmez), görünürlüğe dokunulmaz (oyun kodu kendi `visible` değerini
## yönetiyor; ekran dışı çizim zaten kırpılır). `margin <= 0` hepsini uyandırır. Uyuyan parça sayısını döndürür.
func update_chunks(focus_x: float, margin: float) -> int:
	var sleeping := 0
	for cname in CHUNK_CONTAINERS:
		var c := get_node_or_null(NodePath(String(cname)))
		if c == null:
			continue
		for n in c.get_children():
			var n2 := n as Node2D
			if n2 == null:
				continue
			var near := margin <= 0.0 or absf(n2.global_position.x - focus_x) <= margin
			if set_chunk_awake(n2, near):
				continue
			sleeping += 1
	return sleeping

## Parçayı uyandırır ya da uyutur; uyanıksa true. Asıl `process_mode` meta olarak saklanır.
static func set_chunk_awake(n: Node, awake: bool) -> bool:
	if awake:
		if n.has_meta(META_SLEEP):
			n.process_mode = n.get_meta(META_SLEEP) as Node.ProcessMode
			n.remove_meta(META_SLEEP)
		return true
	if not n.has_meta(META_SLEEP):
		n.set_meta(META_SLEEP, n.process_mode)
		n.process_mode = Node.PROCESS_MODE_DISABLED
	return false

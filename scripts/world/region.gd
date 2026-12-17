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

var is_unlocked := true
var is_active := true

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

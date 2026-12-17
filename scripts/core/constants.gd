class_name Const
## Projede ortak kullanılan sabitler. Yeni sabit eklemek koordinatör onayı gerektirir.

# Kaynak türleri (GDD 7.1). MVP'de yalnızca WOOD ve METAL kullanılır.
const RES_WOOD := &"wood"
const RES_METAL := &"metal"
const RES_FOOD := &"food"
const RES_AMMO := &"ammo"
const RES_MEDICINE := &"medicine"
const RES_FUEL := &"fuel"
const ALL_RESOURCES: Array[StringName] = [RES_WOOD, RES_METAL, RES_FOOD, RES_AMMO, RES_MEDICINE, RES_FUEL]

# Birlik rolleri (GDD 6). MVP'de yalnızca WORKER ve SOLDIER kullanılır.
const ROLE_WORKER := &"worker"
const ROLE_SOLDIER := &"soldier"
const ROLE_DOCTOR := &"doctor"
const ROLE_ENGINEER := &"engineer"

# Gruplar
const GROUP_PLAYER := &"player"
const GROUP_UNITS := &"units"
const GROUP_ZOMBIES := &"zombies"
const GROUP_BUILDINGS := &"buildings"
const GROUP_BUILD_SITES := &"build_sites"
const GROUP_INTERACTABLES := &"interactables"
const GROUP_SAVEABLE := &"saveable"
const GROUP_UNIT_MANAGER := &"unit_manager"
const GROUP_REGIONS := &"regions"
const GROUP_OBSTACLES := &"obstacles"

# Fizik katmanları (project.godot layer_names ile aynı sıra). Maske için: 1 << (LAYER - 1)
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_UNITS := 3
const LAYER_ENEMIES := 4
const LAYER_BUILDINGS := 5
const LAYER_INTERACTABLES := 6
## Bölge engelleri (enkaz, yıkık köprü): oyuncu ve birlikler çarpışır, zombiler geçer.
const LAYER_OBSTACLES := 7

static func layer_bit(layer: int) -> int:
	return 1 << (layer - 1)

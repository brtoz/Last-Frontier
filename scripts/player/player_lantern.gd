class_name PlayerLantern
extends NightLight
## Fener (A4 ekipmanı `fener`): sahipse gece oyuncunun çevresinde geniş bir ışık. Mevcut gece ışığı
## yöntemini (NightLight: karanlıkla parlar, kaliteye uyar) kullanır; fener yoksa enerjisi 0'dır.
## Oyuncu sahnesinde "Lantern" adlı çocuk.

const EQUIPMENT_ID := &"fener"

## Fener varken tam karanlıktaki enerji.
@export var lantern_energy := 0.9
## Sahiplik denetim aralığı (sn; kayıt yüklenince de yakalanır).
@export var check_interval := 0.5

var _wait := 0.0

func _ready() -> void:
	super._ready()
	EventBus.equipment_found.connect(func(_id: StringName) -> void: refresh())
	refresh()
	set_process(true)

func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = check_interval
		refresh()

func has_lantern() -> bool:
	return Equipment.has(EQUIPMENT_ID)

## Fenere sahipliğe göre enerjiyi ayarlar.
func refresh() -> void:
	var target := lantern_energy if has_lantern() else 0.0
	if is_equal_approx(target, max_energy) and is_node_ready():
		return
	max_energy = target
	set_darkness(DayNightVisual.darkness)

class_name AmmoWorkshop
extends SoldierBonusBuilding
## Mühimmat Atölyesi (Aşama 3, KARARLAR 108). Mermi savaşta harcanmaz; yalnız askere çevirmenin, bu atölyeyi
## geliştirmenin ve silah araştırmalarının bedelidir. Atölye:
## - ayakta durdukça asker hasarını artırır (+%10; seviye 2'de +%15, seviye 3'te +%20): `SoldierBonusBuilding`,
## - her gün doğumunda işçisiz ve girdisiz `data.daily_yield` (bir silahlık mermi) hazırlar: bulunan mermi bitse de
##   yeni asker yetişebilsin.
## Kayıt: son hazırladığı gün.

## En son mermi hazırlanan gün (kurulduğu gün sayılmaz).
var last_yield_day := 0

func _ready() -> void:
	super._ready()
	last_yield_day = DayNightManager.day
	EventBus.day_started.connect(_on_day_started)

func _on_day_started(day: int) -> void:
	if day <= last_yield_day or SaveManager.is_loading() or data == null:
		return
	last_yield_day = day
	for type: StringName in data.daily_yield:
		ResourceManager.add(type, int(data.daily_yield[type]))

# --- Kayıt (BuildSite verisinin "building" alanında) ---
func get_state_data() -> Dictionary:
	return {"last_yield_day": last_yield_day}

## Eski kayıtta (üretim binasıyken) alan yok: yüklendiği gün hazırlamış sayılır.
func apply_state_data(d: Dictionary) -> void:
	last_yield_day = int(d.get("last_yield_day", last_yield_day))

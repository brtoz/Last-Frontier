class_name Workshop
extends ProductionBuilding
## Odun ve Metal Atölyesi (Aşama 9, A2, GDD 8.2). Çiftlik üretim modeli (ProductionBuilding): işçi gündüz
## PRODUCE işinde çalışır, iş `production_multiplier()` (seviye × `production_speed` × Jeneratör) ile birikir,
## parti bitince ürün stoğa girer (Aşama 1b). Eskiden ürün gün doğumunu beklerdi: o kayıtlardaki `pending`
## yüklemeden sonra stoğa geçer, depoya sığmayan kısım yer açılana kadar bekler.

## Eski kayıttan kalan, stoğa girmeyi bekleyen ürün.
var pending := 0

func _process(delta: float) -> void:
	super._process(delta)
	if pending > 0 and not SaveManager.is_loading():
		_flush_pending()

func _flush_pending() -> void:
	var space := ResourceManager.free_space(data.produce_type)
	var n := pending if space < 0 else mini(pending, space)
	if n > 0:
		pending -= n
		ResourceManager.add(data.produce_type, n)

func get_state_data() -> Dictionary:
	var d := super.get_state_data()
	if pending > 0:
		d["pending"] = pending
	return d

func apply_state_data(d: Dictionary) -> void:
	super.apply_state_data(d)
	pending = maxi(int(d.get("pending", 0)), 0)

class_name MilestonePoint
extends Interactable
## Kilometre taşı panosu (KARARLAR 115); Karargâh sahnesinin çocuğudur, durum `MilestoneManager`'dadır.
## Seçim hakkı beklerken görünür. Lider yanına gelince üstünde üç kartlı balon (`BonusBalloon`) açılır: karta
## dokunmak seçer, aynı karta yeniden dokunmak onaylar. Oyun durmaz; seçim istenildiği kadar bekleyebilir.
## Yönetici yokken (tek başına kurulan Karargâh, testler) pano gizlidir.

var _manager: MilestoneManager
var _shown := false

func _ready() -> void:
	super._ready()
	_manager = MilestoneManager.find(get_tree())
	visible = false
	_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if _manager == null:
		_manager = MilestoneManager.find(get_tree())
	var on := _manager != null and _manager.has_pending()
	if on == _shown and visible == on:
		return
	_shown = on
	visible = on
	set_deferred("monitorable", on)

func manager() -> MilestoneManager:
	return _manager

## Gece dövüşünde (yakında zombi) pano seçilmez: kartlar ekranı kapatmasın.
func can_interact(actor: Node) -> bool:
	return _manager != null and _manager.has_pending() and not (actor is Player and (actor as Player).is_in_night_fight())

func get_prompt() -> String:
	return tr("Bonus seç: karta dokun, onaylamak için yeniden dokun")

func top_y() -> float:
	return -40.0

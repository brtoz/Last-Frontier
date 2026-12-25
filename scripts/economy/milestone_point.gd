class_name MilestonePoint
extends Interactable
## Kilometre taşı panosu (KARARLAR 115); Karargâh sahnesinin çocuğudur, durum `MilestoneManager`'dadır.
## Seçim hakkı beklerken görünür. Lider yanına gelince üstünde üç kartlı balon (`BonusBalloon`) açılır: karta
## dokunmak seçer, aynı karta yeniden dokunmak onaylar. Oyun durmaz; seçim istenildiği kadar bekleyebilir.
## Yönetici yokken (tek başına kurulan Karargâh, testler) pano gizlidir.

const MARK_Y := -44.0
const MARK_BOB := 3.0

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
	if on:
		queue_redraw()  # salınan işaret
	if on == _shown and visible == on:
		return
	_shown = on
	visible = on
	set_deferred("monitorable", on)

## Bekleyen hak varken panonun üstünde salınan ok (ikmal sandığındakiyle aynı işaret): küçük pano gözden kaçmasın.
func _draw() -> void:
	if not _shown:
		return
	var y := MARK_Y + roundf(sin(Time.get_ticks_msec() / 250.0) * MARK_BOB)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, y - 8), Vector2(8, y - 8), Vector2(0, y + 2)]), UiStyle.INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, y - 7), Vector2(6, y - 7), Vector2(0, y)]), UiStyle.LAMP)

func manager() -> MilestoneManager:
	return _manager

## Gece dövüşünde (yakında zombi) pano seçilmez: kartlar ekranı kapatmasın.
func can_interact(actor: Node) -> bool:
	return _manager != null and _manager.has_pending() and not (actor is Player and (actor as Player).is_in_night_fight())

func get_prompt() -> String:
	return tr("Bonus seç: karta dokun, onaylamak için yeniden dokun")

func top_y() -> float:
	return -40.0

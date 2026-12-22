class_name HqAlarm
extends Control
## Karargâh alarmı (KARARLAR 82): Karargâh dövülmeye başlayınca `raised` yayılır (HUD bildirimi ve ses).
## Karargâh ekranda değilse üst ortada, saldırı sürdükçe yanıp sönen adı ve can çubuğu durur; ekrandaysa
## binanın kendi çubuğu (`BuildingHealthBar`) yeter.

signal raised

## Son darbeden sonra alarmın sürdüğü ve yeniden duyurulmadan geçmesi gereken süre (sn).
const ALARM_SEC := 4.0
const REPEAT_SEC := 15.0
const BAR := Vector2(90, 6)
const TOP := 74.0

var _left := 0.0
var _wait := 0.0
var _time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.building_attacked.connect(_on_building_attacked)

func _process(delta: float) -> void:
	_wait = maxf(_wait - delta, 0.0)
	if _left <= 0.0:
		return
	_left = maxf(_left - delta, 0.0)
	_time += delta
	queue_redraw()

func _on_building_attacked(building: Node) -> void:
	if not building is Headquarters:
		return
	_left = ALARM_SEC
	if _wait <= 0.0:
		_wait = REPEAT_SEC
		raised.emit()

## Karargâh şu an dövülüyor mu.
func is_active() -> bool:
	return _left > 0.0

## Ekrandaki çubuk görünüyor mu (saldırı sürüyor ve Karargâh ekran dışında).
func is_bar_visible() -> bool:
	var hq := SettlementBounds.headquarters(get_tree())
	if not is_active() or hq == null:
		return false
	var sx := (get_viewport().get_canvas_transform() * hq.global_position).x
	return sx < 0.0 or sx > size.x

func bar_rect() -> Rect2:
	return Rect2(Vector2(roundf((size.x - BAR.x) * 0.5), TOP + UiStyle.safe_insets(size).y), BAR)

func _draw() -> void:
	if not is_bar_visible():
		return
	var hq := SettlementBounds.headquarters(get_tree())
	var r := bar_rect()
	var text := tr(hq.data.display_name)
	var font := get_theme_default_font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE).x
	var pos := Vector2(roundf(r.get_center().x - w * 0.5), r.position.y - 4.0)
	draw_string(font, pos + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.INK)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE,
			UiStyle.LAMP if fmod(_time, 0.4) < 0.2 else UiStyle.BAD)
	BuildingHealthBar.draw_bar(self, r.position, r.size, hq.health.health / maxf(hq.health.max_health, 0.001))

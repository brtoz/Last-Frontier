class_name QuestArrow
extends Control
## Görev satırındaki hedefin yönünü ekran kenarında gösteren küçük lamba sarısı ok (Aşama 1b). Hedef ekrandaysa
## söner: inşa noktasının kendi işareti var, öteki hedefler görünür. Gece de söner; kenar o zaman dalganın kırmızı
## oklarına (`WaveArrows`) kalır. Akşam, lider evdeyken, aynı yanda dalga uyarısı varsa yine söner: kenarda tek ok durur.

const ARROW := Vector2(6, 11)
const COLOR := Color("d9973c")
const EDGE := 7.0
## Okun ekran yüksekliğine oranı: üstünde dalga okları (0,46), altında kontroller var.
const HEIGHT_RATIO := 0.6
## Hedef kenardan bu kadar içerideyse ekranda sayılır (px).
const INSET := 16.0
const REFRESH_SEC := 0.1

## Yönü gösterilen görev; Hud verir (görev satırındaki görev). Boş: ok yok.
var quest_id: StringName = &""
var wave_arrows: WaveArrows
var _side := 0
var _timer := 0.0
var _time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	_time += delta
	_timer -= delta
	if _timer <= 0.0:
		refresh()
	if _side != 0:
		queue_redraw()

func refresh() -> void:
	_timer = REFRESH_SEC
	var old := _side
	_side = _compute()
	if old != _side:
		queue_redraw()

## Okun yanı: -1 sol, 1 sağ, 0 ok yok.
func side() -> int:
	return _side

func _compute() -> int:
	if quest_id == &"" or DayNightManager.is_night() or GameState.is_game_over:
		return 0
	var qm := QuestManager.find(get_tree())
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	if qm == null or player == null:
		return 0
	var x := qm.target_x(quest_id, player.global_position.x)
	if is_nan(x):
		return 0
	var sx := (get_viewport().get_canvas_transform() * Vector2(x, 0.0)).x
	var out := -1 if sx < INSET else (1 if sx > size.x - INSET else 0)
	return 0 if out != 0 and wave_arrows != null and wave_arrows.warns_at_dusk(0 if out < 0 else 1) else out

## Okun ekrandaki yeri (güvenli alanın içinde).
func arrow_rect(p_side: int) -> Rect2:
	var ins := UiStyle.safe_insets(size)
	var x := ins.x + EDGE if p_side < 0 else size.x - ins.z - EDGE - ARROW.x
	return Rect2(Vector2(x, roundf(size.y * HEIGHT_RATIO - ARROW.y * 0.5)), ARROW)

func _draw() -> void:
	if _side == 0:
		return
	var r := arrow_rect(_side)
	r.position.x += roundf(sin(_time * 4.0)) * _side  # hafif kıpırtı
	var points := PackedVector2Array([
		Vector2(r.position.x if _side < 0 else r.end.x, r.get_center().y),
		Vector2(r.end.x if _side < 0 else r.position.x, r.position.y),
		Vector2(r.end.x if _side < 0 else r.position.x, r.end.y)])
	points.append(points[0])
	draw_polyline(points, Color(UiStyle.INK, 0.6), 2.0)
	points.remove_at(3)
	draw_colored_polygon(points, Color(COLOR, 0.9))

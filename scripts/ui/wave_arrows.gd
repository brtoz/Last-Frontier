class_name WaveArrows
extends Control
## Gece dalgasının yönünü ekranın sol/sağ kenarında gösteren kırmızı oklar (Aşama 1a). Ekipman gerekmez.
##
## - Akşam (`WaveConfig.side_warning_sec` kala) dalganın geleceği yanlar belirir ve `warned` yayılır.
## - Gece bir yanda doğmamış ya da ekran dışında yaşayan dalga zombisi oldukça ok yanar; zombi görününce
##   ve dalga temizlenince söner.
## - Duvar alarmı: ekranda olmayan bir duvar dövülürken o yandaki ok büyür ve hızla yanıp söner; alarm
##   başlayınca `wall_alarm` yayılır.
## - Telsiz Yükselticisi: oklar sabahtan görünür ve o yandan gelecek (gece: kalan) zombi sayısını yazar. Büyük
##   dalganın sayısını da bir gün önceden verir (`Hud.refresh_horde`).
## Yan, yerleşime göredir: oyuncu uzaktayken de "sağ" yerleşimin sağ duvarı demektir.

## Oklar bu akşam ilk kez belirdi (yanlar: 0 sol, 1 sağ; kalabalık olan önce).
signal warned(sides: Array[int])

## Ekran dışındaki bir duvar dövülmeye başladı (0 sol, 1 sağ). Aynı yan için en çok `ALARM_REPEAT_SEC`'te bir.
signal wall_alarm(side: int)

## Son darbeden sonra alarmın sürdüğü ve yeniden duyurulmadan geçmesi gereken süre (sn).
const ALARM_SEC := 3.0
const ALARM_REPEAT_SEC := 15.0
const ALARM_INSET := 8.0
const RADIO := &"telsiz_yukseltici"
const ARROW := Vector2(14, 22)
const EDGE := 6.0
## Okların ekran yüksekliğine oranı: üstte HUD, altta kontroller var.
const HEIGHT_RATIO := 0.46
const REFRESH_SEC := 0.2

var _counts: Array[int] = [0, 0]
var _alarm_left: Array[float] = [0.0, 0.0]
var _alarm_wait: Array[float] = [0.0, 0.0]
var _warned_day := 0
var _timer := 0.0
var _time := 0.0
## Son çizimde görünen yanlar; değişince (boşalınca da) yeniden çizilir.
var _drawn: Array[int] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.building_attacked.connect(_on_building_attacked)

func _process(delta: float) -> void:
	_time += delta
	_timer -= delta
	for s in 2:
		_alarm_left[s] = maxf(_alarm_left[s] - delta, 0.0)
		_alarm_wait[s] = maxf(_alarm_wait[s] - delta, 0.0)
	if _timer <= 0.0:
		refresh()
	if not sides().is_empty() or not _drawn.is_empty():
		queue_redraw()

func _on_building_attacked(building: Node) -> void:
	var b := building as Building
	if b == null or b.data == null or b.data.id != SettlementBounds.WALL_ID:
		return
	var sx := (get_viewport().get_canvas_transform() * b.global_position).x
	if sx >= 0.0 and sx <= size.x:
		return
	var side := 0 if b.global_position.x < SettlementBounds.hq_x(get_tree()) else 1
	_alarm_left[side] = ALARM_SEC
	if _alarm_wait[side] <= 0.0:
		_alarm_wait[side] = ALARM_REPEAT_SEC
		wall_alarm.emit(side)

## O yanda ekran dışındaki bir duvar şu an dövülüyor mu.
func is_alarmed(side: int) -> bool:
	return _alarm_left[side] > 0.0 and _wave_running()

func _wave_running() -> bool:
	var wm := _wave_manager()
	return DayNightManager.is_night() and wm != null and wm.wave_active

## Okları hemen yeniden hesaplar.
func refresh() -> void:
	_timer = REFRESH_SEC
	var old := _counts
	_counts = _compute()
	if old != _counts:
		queue_redraw()
	if _is_dusk() and _warned_day != DayNightManager.day and not sides().is_empty():
		_warned_day = DayNightManager.day
		warned.emit(sides())

## Oku yanan yanlar (0 sol, 1 sağ), kalabalık olan önce.
func sides() -> Array[int]:
	var out: Array[int] = []
	for s in [0, 1]:
		if _counts[s] > 0 or is_alarmed(s):
			out.append(s)
	if out.size() == 2 and _counts[1] > _counts[0]:
		out.reverse()
	return out

## Ekranda şu an çizili duran yanlar (testler için).
func drawn_sides() -> Array[int]:
	return _drawn

## Okun yanında yazan sayı ("" : Telsiz Yükselticisi yok ya da ok yanmıyor).
func count_text(side: int) -> String:
	return str(_counts[side]) if _counts[side] > 0 and Equipment.has(RADIO) else ""

## Okun ekrandaki yeri (güvenli alanın içinde).
func arrow_rect(side: int) -> Rect2:
	var ins := UiStyle.safe_insets(size)
	var x := ins.x + EDGE if side == 0 else size.x - ins.z - EDGE - ARROW.x
	return Rect2(Vector2(x, size.y * HEIGHT_RATIO - ARROW.y * 0.5), ARROW)

func _is_dusk() -> bool:
	var wm := _wave_manager()
	return wm != null and not DayNightManager.is_night() \
			and DayNightManager.day_length - DayNightManager.phase_time <= wm.config.side_warning_sec

func _compute() -> Array[int]:
	var none: Array[int] = [0, 0]
	var wm := _wave_manager()
	if wm == null or GameState.is_game_over:
		return none
	if not DayNightManager.is_night():
		return wm.next_wave_counts() if _is_dusk() or Equipment.has(RADIO) else none
	if not wm.wave_active:
		return none
	var counts := wm.unspawned_counts()
	var to_screen := get_viewport().get_canvas_transform()
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	var at_home := player == null or SettlementBounds.contains(get_tree(), player.global_position.x, size.x * 0.5)
	for z in wm.living_zombies():
		var sx := (to_screen * z.global_position).x
		if sx >= 0.0 and sx <= size.x:
			continue
		# Evdeyken zombinin şu an olduğu yan; uzaktayken geldiği yan.
		var left := sx < 0.0 if at_home else z.spawn_x < SettlementBounds.hq_x(get_tree())
		counts[0 if left else 1] += 1
	return counts

func _wave_manager() -> WaveManager:
	return get_tree().get_first_node_in_group(WaveManager.GROUP) as WaveManager if is_inside_tree() else null

func _draw() -> void:
	_drawn = sides()
	# Akşam ve gece nabız gibi yanar; Telsiz Yükselticisi'nin gündüz oku sakin durur.
	var urgent := DayNightManager.is_night() or _is_dusk()
	var alpha := 0.82 + 0.18 * sin(_time * TAU * 0.9) if urgent else 0.55
	for side in _drawn:
		var r := arrow_rect(side)
		if is_alarmed(side):
			var on := fmod(_time, 0.4) < 0.2
			r.position.x += ALARM_INSET if side == 0 else -ALARM_INSET  # büyüyen ok kenardan taşmasın
			_draw_arrow(r, side, Color(UiStyle.INK, 1.0), 6.0)
			_draw_arrow(r, side, UiStyle.LAMP if on else UiStyle.BAD, 4.0)
		else:
			_draw_arrow(r, side, Color(UiStyle.INK, alpha), 2.0)
			_draw_arrow(r, side, Color(UiStyle.BAD, alpha), 0.0)
		var text := count_text(side)
		if text != "":
			var font := get_theme_default_font()
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE).x
			var pos := Vector2(r.end.x + 5.0 if side == 0 else r.position.x - 5.0 - w, r.get_center().y + 4.0)
			draw_string(font, pos + Vector2.ONE, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.INK)
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.PAPER)

## Kenara bakan üçgen; `grow` koyu dış çizgi payı.
func _draw_arrow(r: Rect2, side: int, color: Color, grow: float) -> void:
	var g := r.grow(grow)
	var tip := Vector2(g.position.x - grow if side == 0 else g.end.x + grow, g.get_center().y)
	var back := g.end.x if side == 0 else g.position.x
	draw_colored_polygon(PackedVector2Array([tip, Vector2(back, g.position.y - grow * 0.5), Vector2(back, g.end.y + grow * 0.5)]), color)

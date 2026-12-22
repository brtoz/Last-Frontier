class_name CostSlots
extends Control
## Nesnenin üstündeki bedel yuvaları (Aşama 1b): her kaynak bir satır, her birim oyunun kendi kaynak
## simgesiyle bir yuva. Boş yuvada simge açık zeminde soluktur; basılı tuttukça tek tek dolar (`HoldPayment`). Stoğun
## yetmediği yuvaların kenarı kırmızıdır; ödeme oraya gelince titrer. Bir satıra `MAX_SLOTS` yuvadan çoğu
## sığmaz: büyük bedelde her yuva birkaç birim sayılır ve satırın sonunda miktar yazar.
## Ekran katmanında çizilir (gece kararmaz, ekran dışına taşmaz); yerini `ContextButton` verir.

const MAX_SLOTS := 12
const SLOT := 18.0
const GAP := 1.0
const ROW_GAP := 2.0
const COUNT_GAP := 4.0
## Titremenin genliği (px) ve parmak kalktıktan sonra sürdüğü süre (sn).
const SHAKE := 2.0
const SHAKE_HOLD := 0.35
## Boş yuvanın zemini açık taş: koyu simge (odun) soluk da olsa üstünde seçilir. Dolu yuva lamba sarısı zemin ve
## kenarla, tam renkli simgeyle ayrılır.
const EMPTY_BACK := UiStyle.STONE_MID
const FULL_BACK := Color("8a6420")
const EMPTY_ICON_ALPHA := 0.6

var target: Interactable = null
var cost: Dictionary = {}

var _payment: HoldPayment = null
var _seen_denials := 0
var _shake_left := 0.0
var _time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Gösterilecek nesne ve bedel (boş bedel: gizli). `payment`: oyuncunun ödemesi (yoksa null).
func show_cost(t: Interactable, c: Dictionary, payment: HoldPayment) -> void:
	var denials := payment.denials if payment != null else 0
	if t != target or payment != _payment:
		_shake_left = 0.0
		_seen_denials = denials
	target = t
	cost = c
	_payment = payment
	visible = not c.is_empty()
	if visible and (denials != _seen_denials or (payment != null and payment.target == t and payment.is_short())):
		_shake_left = SHAKE_HOLD
	_seen_denials = denials
	size = slots_size()
	queue_redraw()

func _process(delta: float) -> void:
	_time += delta
	_shake_left = maxf(_shake_left - delta, 0.0)

func slots_size() -> Vector2:
	if cost.is_empty():
		return Vector2.ZERO
	var w := 0.0
	for type in cost:
		w = maxf(w, _row_width(type))
	return Vector2(ceilf(w), cost.size() * (SLOT + ROW_GAP) - ROW_GAP)

## Satırdaki yuva sayısı.
func slot_count(type: StringName) -> int:
	return mini(int(cost.get(type, 0)), MAX_SLOTS)

func filled_slots(type: StringName) -> int:
	var units := _payment.filled(target, type) if _payment != null else 0
	return _slots_for(type, units)

## Stoğun yetmediği yuvalar.
func missing_slots(type: StringName) -> int:
	return slot_count(type) - _slots_for(type, ResourceManager.get_amount(type))

func is_shaking() -> bool:
	return visible and _shake_left > 0.0

## Satır sonundaki miktar yazısı (her birimin kendi yuvası varsa boş).
func count_text(type: StringName) -> String:
	var n := int(cost.get(type, 0))
	return str(n) if n > MAX_SLOTS else ""

## `units` birimin tam doldurduğu yuva sayısı.
func _slots_for(type: StringName, units: int) -> int:
	var n := int(cost.get(type, 0))
	return 0 if n <= 0 else floori(float(mini(units, n)) * slot_count(type) / n)

func _row_width(type: StringName) -> float:
	var w := slot_count(type) * (SLOT + GAP) - GAP
	var text := count_text(type)
	if text != "":
		w += COUNT_GAP + get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE).x
	return w

func _draw() -> void:
	var y := 0.0
	for type: StringName in cost:
		var x := roundf((size.x - _row_width(type)) * 0.5)
		var n := slot_count(type)
		var full := filled_slots(type)
		var enough := n - missing_slots(type)
		var tex := UiIcons.resource_icon(type)
		for i in n:
			var missing := i >= enough
			var at := Vector2(x + i * (SLOT + GAP), y)
			if missing and is_shaking():
				at.x += roundf(SHAKE * sin(_time * 45.0 + i))
			_draw_slot(Rect2(at, Vector2(SLOT, SLOT)), type, tex, i < full, missing)
		var text := count_text(type)
		if text != "":
			var pos := Vector2(x + n * (SLOT + GAP) - GAP + COUNT_GAP, y + SLOT * 0.5 + 4.0)
			var font := get_theme_default_font()
			draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.INK)
			draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.BAD if enough < n else UiStyle.PAPER)
		y += SLOT + ROW_GAP

func _draw_slot(r: Rect2, type: StringName, tex: Texture2D, full: bool, missing: bool) -> void:
	var back := FULL_BACK if full else EMPTY_BACK
	if missing and is_shaking():
		back = UiStyle.BAD.darkened(0.45)
	draw_rect(r, Color(back, 0.95))
	draw_rect(r.grow(-0.5), UiStyle.LAMP if full else (UiStyle.BAD if missing else UiStyle.STONE_LIGHT), false, 1.0)
	var tint := Color(1, 1, 1, 1.0 if full else EMPTY_ICON_ALPHA)
	if tex != null:
		draw_texture(tex, r.position + Vector2.ONE, tint)
	else:
		draw_rect(r.grow(-5.0), UiStyle.resource_color(type) * tint)

## `block` boyutundaki kutunun sol üst köşesi: `anchor`ın üstünde ortalı, `area` içinde ve `avoid`
## dikdörtgenlerinin altında (HUD, bildirim, ipucu).
static func place(block: Vector2, anchor: Vector2, area: Rect2, avoid: Array[Rect2]) -> Vector2:
	var p := Vector2(anchor.x - block.x * 0.5, anchor.y - block.y)
	p = p.clamp(area.position, (area.end - block).max(area.position))
	for i in avoid.size():
		for r in avoid:
			if r.has_area() and r.intersects(Rect2(p, block)):
				p.y = r.end.y + 2.0
	p.y = minf(p.y, maxf(area.end.y - block.y, area.position.y))
	return p.round()

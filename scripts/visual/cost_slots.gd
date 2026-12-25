class_name CostSlots
extends Control
## Nesnenin üstündeki bedel (Aşama 1b, KARARLAR 118): her kaynak için bir halka; ortasında kaynağın simgesi, yanında
## miktarı durur ve hepsi tek satırdadır. Basılı tuttukça halka birim birim dolar (`HoldPayment`). Stoğun yetmediği
## pay halkada kırmızıdır, sayı da kırmızı yazar; ödeme oraya gelince o halka titrer.
## Bir halka en çok `MAX_SLOTS` adımda dolar: büyük bedelde her adım birkaç birim sayılır.
## Ekran katmanında çizilir (gece kararmaz, ekran dışına taşmaz); yerini `ContextButton` verir.

const MAX_SLOTS := 12
## Halkanın çapı ve kalınlığı, halka ile sayının ve iki kaynağın arası.
const RING := 26.0
const RING_WIDTH := 3.0
const COUNT_GAP := 3.0
const GAP := 10.0
## Titremenin genliği (px) ve parmak kalktıktan sonra sürdüğü süre (sn).
const SHAKE := 2.0
const SHAKE_HOLD := 0.35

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
	var w := -GAP
	for type in cost:
		w += _chip_width(type) + GAP
	return Vector2(ceilf(w), RING)

## Halkanın adım sayısı.
func slot_count(type: StringName) -> int:
	return mini(int(cost.get(type, 0)), MAX_SLOTS)

func filled_slots(type: StringName) -> int:
	var units := _payment.filled(target, type) if _payment != null else 0
	return _slots_for(type, units)

## Stoğun yetmediği adımlar.
func missing_slots(type: StringName) -> int:
	return slot_count(type) - _slots_for(type, ResourceManager.get_amount(type))

func is_shaking() -> bool:
	return visible and _shake_left > 0.0

## Halkanın yanındaki miktar.
func count_text(type: StringName) -> String:
	return str(int(cost.get(type, 0)))

## `units` birimin tam doldurduğu yuva sayısı.
func _slots_for(type: StringName, units: int) -> int:
	var n := int(cost.get(type, 0))
	return 0 if n <= 0 else floori(float(mini(units, n)) * slot_count(type) / n)

func _chip_width(type: StringName) -> float:
	return RING + COUNT_GAP + get_theme_default_font().get_string_size(count_text(type), HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE).x

func _draw() -> void:
	var x := 0.0
	var font := get_theme_default_font()
	for type: StringName in cost:
		var missing := missing_slots(type) > 0
		var at := Vector2(x, 0.0)
		if missing and is_shaking():
			at.x += roundf(SHAKE * sin(_time * 45.0))
		_draw_ring(at + Vector2.ONE * RING * 0.5, type, missing)
		var text := count_text(type)
		var pos := at + Vector2(RING + COUNT_GAP, RING * 0.5 + 5.0)
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, 4, UiStyle.INK)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiStyle.FONT_SIZE, UiStyle.BAD if missing else UiStyle.PAPER)
		x += _chip_width(type) + GAP

func _draw_ring(c: Vector2, type: StringName, missing: bool) -> void:
	var n := maxf(slot_count(type), 1.0)
	var r := RING * 0.5 - RING_WIDTH * 0.5
	draw_circle(c, RING * 0.5, Color(UiStyle.BAD.darkened(0.6) if missing and is_shaking() else UiStyle.INK, 0.78))
	draw_arc(c, r, 0.0, TAU, 32, Color(UiStyle.STONE_LIGHT, 0.45), RING_WIDTH)
	var top := -PI * 0.5
	if missing:
		draw_arc(c, r, top + TAU * (n - missing_slots(type)) / n, top + TAU, 32, UiStyle.BAD, RING_WIDTH)
	var full := filled_slots(type) / n
	if full > 0.0:
		draw_arc(c, r, top, top + TAU * full, 32, UiStyle.LAMP, RING_WIDTH)
	var tex := UiIcons.resource_icon(type)
	if tex != null:
		draw_texture(tex, (c - tex.get_size() * 0.5).round())
	else:
		draw_circle(c, 5.0, UiStyle.resource_color(type))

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

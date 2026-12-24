class_name ResearchBalloon
extends Control
## Araştırma Masası'nın üstündeki seçim balonu (KARARLAR 110). Oyunu durdurmaz: en çok üç öneri
## (`ResearchManager.choices`) kart olarak durur; kartta ad, kısa etki ve bedel yazar, yetmeyen kaynak kırmızıdır.
## Kart basılı tutulunca o araştırma ödenir (tek dokunuş); kısa dokunuş yalnız seçer, sonra ekranın herhangi bir
## yerine basılı tutmak seçileni öder. "Tümü" yönetim ekranını Araştırma sekmesinde açar.
## Dokunuşu `TouchControls` yakalar, yerini `ContextButton` verir; ödeme her bedelli nesnedeki gibi `HoldPayment`'tır.

const MAX_CARDS := 3
const CARD := Vector2(144, 62)
const ALL_WIDTH := 42.0
const GAP := 4.0
const BAR_HEIGHT := 4.0
## Kartın iç boşluğu ve kenarı.
const PAD := 5
## Dokunuş kartın bu kadar (px) dışına da sayılır.
const TOUCH_SLOP := 2.0

var site: BuildSite = null

var _payment: HoldPayment = null
var _cards: Array[PanelContainer] = []
var _ids: Array[StringName] = []
var _all: PanelContainer
## Kartların içeriği değişti mi: araştırmalar, eksikler, dil.
var _shown := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiStyle.make_theme()
	_all = _make_box(Vector2(ALL_WIDTH, CARD.y))
	var l := UiStyle.label_t("Tümü", UiStyle.LAMP)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_all.add_child(l)
	visible = false

## `s` seçim bekleyen masaysa balonu gösterir (true), değilse gizler. Masa değişince ya da lider ayrılınca seçim
## ilk öneriye döner.
func show_for(s: BuildSite, payment: HoldPayment) -> bool:
	var rm := ResearchManager.find(get_tree()) if is_inside_tree() else null
	var next := s.desk_research() if s != null and rm != null else null
	if next == null:
		if site != null:
			site = null
			visible = false
			if rm != null:
				rm.pick(&"")
		return false
	if s != site:
		site = s
		# Seçim balon açıkken kendiliğinden kaymasın: stok değişince ödeme yarıda kesilirdi.
		rm.pick(next.id)
	_payment = payment
	visible = true
	_refresh(rm, next.id)
	return true

func _refresh(rm: ResearchManager, selected: StringName) -> void:
	var list := rm.choices(MAX_CARDS)
	var missing: Array[Dictionary] = []
	for r in list:
		missing.append(_missing(r))
	var key := str(list.map(func(r: ResearchData) -> StringName: return r.id), missing, TranslationServer.get_locale())
	if key != _shown:
		_shown = key
		_rebuild(list, missing)
	for i in _cards.size():
		var on := _ids[i] == selected
		var border := UiStyle.LAMP if on else UiStyle.STONE_MID
		if on and _payment != null and _payment.target == site and _payment.is_short():
			border = UiStyle.BAD
		var sb := _cards[i].get_theme_stylebox("panel") as StyleBoxFlat
		sb.border_color = border
		sb.bg_color = Color(UiStyle.STONE_DARK if on else UiStyle.DUSK_SHADOW, 0.95)
		var bar := _cards[i].get_node("Bar") as Bar
		bar.ratio = _payment.progress(site) if on and _payment != null else 0.0

func _rebuild(list: Array[ResearchData], missing: Array[Dictionary]) -> void:
	for c in _cards:
		remove_child(c)
		c.queue_free()
	_cards.clear()
	_ids.clear()
	UiStyle.retranslate(_all)
	var x := 0.0
	for i in list.size():
		var card := _make_box(CARD)
		card.position = Vector2(x, 0.0)
		card.add_child(_content(list[i], missing[i]))
		var bar := Bar.new()
		bar.name = "Bar"
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(bar)
		_cards.append(card)
		_ids.append(list[i].id)
		x += CARD.x + GAP
	_all.position = Vector2(x, 0.0)
	size = Vector2(x + ALL_WIDTH, CARD.y)

func _content(r: ResearchData, missing: Dictionary) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 0)
	box.add_child(UiStyle.make_label(tr(r.title), UiStyle.PAPER))
	var effect := UiStyle.make_label(tr(r.short_effect), UiStyle.GOOD)
	effect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(effect)
	box.add_child(UiIcons.cost_box(r.cost, "", missing))
	return box

## Kartın dibinde, yazıların altında dolan ödeme çubuğu.
class Bar extends Control:
	var ratio := 0.0:
		set(value):
			if not is_equal_approx(ratio, value):
				ratio = value
				queue_redraw()
	func _draw() -> void:
		if ratio > 0.0:
			draw_rect(Rect2(-PAD, size.y + PAD - BAR_HEIGHT, roundf((size.x + PAD * 2.0) * ratio), BAR_HEIGHT), UiStyle.LAMP)

func _make_box(s: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiStyle.flat_box(Color(UiStyle.DUSK_SHADOW, 0.95), UiStyle.STONE_MID, 1, PAD))
	p.custom_minimum_size = s
	p.size = s
	add_child(p)
	return p

static func _missing(r: ResearchData) -> Dictionary:
	var out := {}
	for type in r.cost:
		if ResourceManager.get_amount(StringName(type)) < int(r.cost[type]):
			out[type] = true
	return out

# --- Dokunuş (ekran koordinatı) ---
## Bu noktadaki kartın araştırması; kart yoksa &"".
func research_at(pos: Vector2) -> StringName:
	if is_visible_in_tree():
		for i in _cards.size():
			if _cards[i].get_global_rect().grow(TOUCH_SLOP).has_point(pos):
				return _ids[i]
	return &""

func is_on_all(pos: Vector2) -> bool:
	return is_visible_in_tree() and _all.get_global_rect().grow(TOUCH_SLOP).has_point(pos)

## Karta basıldı: seçer. false: burada kart yok.
func select_at(pos: Vector2) -> bool:
	var id := research_at(pos)
	if id == &"":
		return false
	ResearchManager.find(get_tree()).pick(id)
	return true

# --- Testler ve belgeler ---
func shown_ids() -> Array[StringName]:
	return _ids.duplicate()

func card_rect(i: int) -> Rect2:
	return _cards[i].get_global_rect()

func all_rect() -> Rect2:
	return _all.get_global_rect()

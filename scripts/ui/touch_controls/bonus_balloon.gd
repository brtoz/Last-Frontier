class_name BonusBalloon
extends Control
## Kilometre taşı panosunun üstündeki seçim balonu (KARARLAR 115). Oyunu durdurmaz: önerilen bonuslar
## (`MilestoneManager.offer`) kart olarak durur; kartta ad ve kısa etki yazar. Karta dokunmak onu seçer (sarı kenar,
## altında "Onayla: yeniden dokun"), seçili karta yeniden dokunmak bonusu alır. Lider panodan ayrılınca seçim silinir.
## Dokunuşu `TouchControls` yakalar, yerini `ContextButton` verir.

const CARD := Vector2(134, 50)
const GAP := 4.0
const PAD := 5
## Dokunuş kartın bu kadar (px) dışına da sayılır.
const TOUCH_SLOP := 2.0

var point: MilestonePoint = null

var _cards: Array[PanelContainer] = []
var _ids: Array[StringName] = []
var _selected: StringName = &""
## Kartların içeriği değişti mi: öneri, seçim, dil.
var _shown := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiStyle.make_theme()
	visible = false

## `p` seçim bekleyen panoysa balonu gösterir (true), değilse gizler.
func show_for(p: MilestonePoint) -> bool:
	var m := p.manager() if p != null else null
	if m == null or not m.has_pending():
		if point != null:
			point = null
			_selected = &""
			visible = false
		return false
	if p != point:
		point = p
		_selected = &""
	visible = true
	_refresh(m)
	return true

func _refresh(m: MilestoneManager) -> void:
	var list := m.offer()
	var key := str(list.map(func(b: MilestoneBonus) -> StringName: return b.id), _selected, TranslationServer.get_locale())
	if key == _shown:
		return
	_shown = key
	for c in _cards:
		remove_child(c)
		c.queue_free()
	_cards.clear()
	_ids.clear()
	var x := 0.0
	for b in list:
		var on := b.id == _selected
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_stylebox_override("panel", UiStyle.flat_box(Color(UiStyle.STONE_DARK if on else UiStyle.DUSK_SHADOW, 0.95),
				UiStyle.LAMP if on else UiStyle.STONE_MID, 1, PAD))
		card.custom_minimum_size = CARD
		card.size = CARD
		card.position = Vector2(x, 0.0)
		var box := VBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 0)
		var effect := UiStyle.make_label(tr(b.short_effect), UiStyle.GOOD)
		effect.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for l: Label in [UiStyle.make_label(tr(b.title), UiStyle.PAPER), effect,
				UiStyle.make_label(tr("Onayla: yeniden dokun") if on else tr("Seç: dokun"), UiStyle.LAMP if on else UiStyle.STONE_LIGHT)]:
			# Uzun çeviri komşu karta taşmasın.
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			box.add_child(l)
		card.add_child(box)
		add_child(card)
		_cards.append(card)
		_ids.append(b.id)
		x += CARD.x + GAP
	size = Vector2(maxf(x - GAP, 0.0), CARD.y)

# --- Dokunuş (ekran koordinatı) ---
## Bu noktadaki kartın bonusu; kart yoksa &"".
func bonus_at(pos: Vector2) -> StringName:
	if is_visible_in_tree():
		for i in _cards.size():
			if _cards[i].get_global_rect().grow(TOUCH_SLOP).has_point(pos):
				return _ids[i]
	return &""

## Karta dokunuldu: ilk dokunuş seçer, seçili karta ikinci dokunuş bonusu alır. false: burada kart yok.
func tap_at(pos: Vector2) -> bool:
	var id := bonus_at(pos)
	if id == &"" or point == null or point.manager() == null:
		return false
	if id == _selected:
		_selected = &""
		point.manager().choose(id)
	else:
		_selected = id
	return true

# --- Testler ve belgeler ---
func shown_ids() -> Array[StringName]:
	return _ids.duplicate()

func selected() -> StringName:
	return _selected

func card_rect(i: int) -> Rect2:
	return _cards[i].get_global_rect()

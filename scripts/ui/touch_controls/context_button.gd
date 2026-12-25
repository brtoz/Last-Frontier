class_name ContextButton
extends TouchButton
## Bağlama duyarlı etkileşim. Yakındaki nesnenin adı (bedelsizse `get_short_prompt()`, bedelliyse `get_short_title()`)
## nesnenin üstünde kutusuz, koyu çevreli yazar; bedelliyse altında bedel halkaları (`CostSlots`) durur.
## Bedelsiz nesne kısa dokunuşla kullanılır, bedelli nesne basılı tutarak ödenir (KARARLAR 88).
## Şerit ve yuvalar ekrandan taşmaz, HUD'un, ipucunun ve menü düğmesinin altına iner.
## Araştırma Masası'nda yuvaların yerine seçim balonu (`ResearchBalloon`), kilometre taşı panosunda bonus kartları
## (`BonusBalloon`) durur.
## Bedelsiz nesnede cümle yerine simge ve kısa metin durur (`Interactable.prompt_icon`, `get_short_prompt`): kaynakta tür ve
## miktar, kilitli noktada kilit ve eksik olan. Tam cümle reddedilen dokunuşun bildirimindedir.
## Araştırma bekleyen yükseltmede cümle yerine kilit ve araştırma simgesi ile araştırmanın adı durur.
## `tap_anywhere` false ise eski görünür düğme de çizilir (dairede kısa "Kullan" yazar).

const BUTTON_TEXT := "Kullan"  # i18n
## Y1: `Interactable.prompt` varsayılanı (çekirdek dosya, çıkarma betiği oradan okumaz). Temel sınıfın istemi
## (sahnede verilen "Topla", "Kurtar"…) burada, ekrana basılırken çevrilir; alt sınıfların hazır çevrilmiş
## istemlerinde ikinci `tr()` etkisizdir.
const DEFAULT_PROMPT := "Etkileşim"  # i18n
## Şerit ile yuvalar ve ikisi ile nesne arasındaki boşluk; ekran kenarı payı (kenarda dalga okları durur).
const BLOCK_GAP := 2.0
const OBJECT_GAP := 5.0
const EDGE := 28.0
## Alçak nesnede (yığın, duvar iskelesi) şerit en az bu yükseklikte durur: yanındaki liderin yüzünü kapatmaz.
const MIN_TOP := -52.0
## İpucu kutusuyla şerit arasında kalan ek boşluk: iki koyu kutu birbirine değip tek kutu gibi okunmasın.
const HINT_GAP := 4.0

## Ekrana dokununca etkileşim (TouchControls dokunuşu yakalar): daire çizilmez ve düğmenin kendisi
## dokunuş almaz. false: eski görünür düğme.
@export var tap_anywhere := true

var target: Node = null
var slots: CostSlots
var balloon: ResearchBalloon
## Kilometre taşı panosunun bonus kartları (KARARLAR 115).
var bonus: BonusBalloon
var _prompt: Label
var _lock: LockIcons
## Kısa istemin önündeki kaynak simgesi (yazıyla tek satır).
var _icon: TextureRect
## Simgeyle sayının arkasındaki koyu hap: bedel halkalarının diliyle aynı.
var _plate: Panel
const PLATE_PAD := Vector2(5.0, 1.0)

## Asma kilit ve araştırma masasının simgesi: "önce araştır".
class LockIcons extends Control:
	## Yanında araştırma masası da dursun mu.
	var research := true:
		set(value):
			if research != value:
				research = value
				size.x = 32.0 if value else 14.0
				queue_redraw()
	func _init() -> void:
		size = Vector2(32, 16)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_rect(Rect2(3, 1, 8, 9), UiStyle.INK, false, 4.0)
		draw_rect(Rect2(3, 1, 8, 9), UiStyle.STONE_LIGHT, false, 2.0)
		draw_rect(Rect2(0, 6, 14, 10), UiStyle.INK)
		draw_rect(Rect2(1, 7, 12, 8), Color("d9973c"))
		draw_rect(Rect2(6, 9, 2, 4), UiStyle.INK)
		var tex := UiIcons.building_icon("research_desk")
		if research and tex != null:
			draw_texture(tex, Vector2(16, 0))

func _ready() -> void:
	action = &"interact"
	super._ready()
	_plate = Panel.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.top_level = true
	_plate.visible = false
	var pill := UiStyle.flat_box(Color(UiStyle.INK, 0.6), Color.TRANSPARENT, 0, 0)
	pill.set_corner_radius_all(9)
	_plate.add_theme_stylebox_override("panel", pill)
	add_child(_plate)
	_prompt = Label.new()
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.add_theme_font_size_override("font_size", 10)
	var bg := StyleBoxEmpty.new()
	bg.set_content_margin_all(3)
	_prompt.add_theme_stylebox_override("normal", bg)
	_prompt.add_theme_color_override("font_color", UiStyle.PAPER)
	_prompt.add_theme_color_override("font_outline_color", Color(UiStyle.INK, 0.9))
	_prompt.add_theme_constant_override("outline_size", 4)
	# Düğmenin değil ekranın koordinatlarında durur (nesneyi izler, düğmenin soluklaşmasından etkilenmez).
	_prompt.top_level = true
	add_child(_prompt)
	_lock = LockIcons.new()
	_lock.top_level = true
	_lock.visible = false
	add_child(_lock)
	_icon = UiIcons.make_icon(null)
	_icon.top_level = true
	_icon.visible = false
	add_child(_icon)
	slots = CostSlots.new()
	slots.name = "CostSlots"
	slots.top_level = true
	slots.visible = false
	add_child(slots)
	balloon = ResearchBalloon.new()
	balloon.name = "ResearchBalloon"
	balloon.top_level = true
	add_child(balloon)
	bonus = BonusBalloon.new()
	bonus.name = "BonusBalloon"
	bonus.top_level = true
	add_child(bonus)
	if tap_anywhere and _label != null:
		_label.visible = false
	EventBus.interaction_target_changed.connect(set_target)
	set_target(null)

func _hit(pos: Vector2) -> bool:
	return false if tap_anywhere else super._hit(pos)

func _draw() -> void:
	if not tap_anywhere:
		super._draw()

## Ekrana dokunuşla etkileşim: hedef varsa `interact` eylemini bir kez yollar. true: yollandı.
func tap() -> bool:
	if not press():
		return false
	release()
	return true

## Basılı tutmanın başı: `interact` eylemi basılı kalır (bedelli hedefte oyuncu ödemeye başlar).
func press() -> bool:
	if not enabled or not is_visible_in_tree():
		return false
	_send(true)
	return true

func release() -> void:
	_send(false)

func _send(pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)

## Hedefin basılı tutarak ödenecek bedeli (yoksa boş).
func target_cost() -> Dictionary:
	return (target as Interactable).pay_cost(_player()) if is_instance_valid(target) and target is Interactable else {}

func set_target(t: Node) -> void:
	target = t
	_refresh()

func _process(_delta: float) -> void:
	if target != null:
		_refresh()

func get_prompt_text() -> String:
	return _prompt.text if _prompt != null else ""

func _refresh() -> void:
	if target != null and not is_instance_valid(target):
		target = null
	var has_target := target != null and target.has_method("get_prompt")
	enabled = has_target
	set_label_text(tr(BUTTON_TEXT) if has_target else "")
	if _prompt == null:
		return
	var cost := target_cost()
	_prompt.visible = has_target
	var p := _player()
	var payment := p.payment if p != null else null
	var lock := (target as Interactable).locked_research() if target is Interactable and cost.is_empty() else ""
	var icon := (target as Interactable).prompt_icon() if target is Interactable and cost.is_empty() and lock == "" else &""
	_lock.visible = has_target and (lock != "" or icon == Interactable.LOCK)
	_lock.research = lock != ""
	_icon.texture = UiIcons.resource_icon(icon) if icon != &"" and icon != Interactable.LOCK else null
	_icon.visible = _icon.texture != null
	_plate.visible = _icon.visible
	if not has_target:
		_prompt.text = ""
	elif lock != "":
		_prompt.text = lock
	elif cost.is_empty():
		_prompt.text = tr((target as Interactable).get_short_prompt() if target is Interactable else target.get_prompt())
	else:
		_prompt.text = tr((target as Interactable).get_short_title(payment != null and payment.is_holding(target)))
	if balloon.show_for(target as BuildSite, payment):
		_prompt.text = tr("Araştırma seç, basılı tut")
		cost = {}
	bonus.show_for(target as MilestonePoint)
	slots.show_cost(target as Interactable, cost, payment)
	if has_target:
		_place()

func _player() -> Player:
	return get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player if is_inside_tree() else null

## Şeridi ve yuvaları nesnenin üstüne dizer.
func _place() -> void:
	_prompt.size = _prompt.get_minimum_size()
	var lead := _icon.size.x if _icon.visible else 0.0
	var body: Control = balloon if balloon.visible else (bonus if bonus.visible else slots)
	var slot_size := body.size if body != slots else slots.slots_size()
	var block := _prompt.size + Vector2(lead, 0.0)
	if body.visible:
		block = Vector2(maxf(block.x, slot_size.x), block.y + BLOCK_GAP + slot_size.y)
	var at := Vector2.ZERO
	if target is Node2D:
		var top := (target as Interactable).top_y() if target is Interactable else VisualKit.DEFAULT_TOP
		at = get_viewport().get_canvas_transform() * ((target as Node2D).global_position + Vector2(0.0, minf(top, MIN_TOP)))
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	var area := Rect2(ins.x + EDGE, ins.y + 4.0, vp.x - ins.x - ins.z - EDGE * 2.0, vp.y - ins.y - ins.w - 8.0)
	var pos := CostSlots.place(block, _above_marks(block, at - Vector2(0.0, OBJECT_GAP)), area, _busy_rects())
	if _lock.visible:
		_lock.position = Vector2(pos.x + roundf((block.x - _lock.size.x) * 0.5), pos.y - _lock.size.y)
	_prompt.position = Vector2(pos.x + roundf((block.x - _prompt.size.x - lead) * 0.5) + lead, pos.y)
	_icon.position = Vector2(_prompt.position.x - lead, pos.y + roundf((_prompt.size.y - _icon.size.y) * 0.5))
	if _plate.visible:
		_plate.position = Vector2(_icon.position.x, pos.y) - PLATE_PAD
		_plate.size = Vector2(lead + _prompt.size.x, _prompt.size.y) + PLATE_PAD * 2.0
	body.position = Vector2(pos.x + roundf((block.x - slot_size.x) * 0.5), pos.y + _prompt.size.y + BLOCK_GAP)

## Komşu noktanın ilerleme çubuğunu ya da görev işaretini örtecekse şerit onun üstüne çıkar. `at`: bloğun alt orta noktası.
func _above_marks(block: Vector2, at: Vector2) -> Vector2:
	var to_screen := get_viewport().get_canvas_transform()
	for n in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var s := n as BuildSite
		if s == null:
			continue
		for mark: Rect2 in [s.progress_rect(), s.goal_mark_rect()]:
			if not mark.has_area():
				continue
			mark = to_screen * mark
			if mark.grow(2.0).intersects(Rect2(at - Vector2(block.x * 0.5, block.y), block)):
				at.y = mark.position.y - 2.0
	return at

## Şerit ve yuvaların kapladığı yer (hedef yoksa alansız).
func block_rect() -> Rect2:
	if _prompt == null or not _prompt.visible:
		return Rect2()
	var r := Rect2(_prompt.position, _prompt.size)
	for body: Control in [slots, balloon, bonus]:
		if body.visible:
			r = r.merge(Rect2(body.position, body.size))
	return r

## Üstüne binilmeyecek arayüz: HUD paneli, görev satırı, bildirimler, Karargâh alarmı, ipucu, telsiz altyazısı, menü ve emir düğmesi.
func _busy_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var controls := get_parent()
	if controls is TouchControls:
		out.append((controls as TouchControls).menu_button.get_global_rect())
		if (controls as TouchControls).order_button.visible:
			out.append((controls as TouchControls).order_button.get_global_rect())
	var ui := controls.get_parent() if controls != null else null
	if ui == null:
		return out
	var hud := ui.get_node_or_null("Hud") as Hud
	if hud != null and hud.is_visible_in_tree():
		out.append_array([hud.panel_rect(), hud.quest_rect(), hud.notice_rect()])
		if hud.hq_alarm.is_bar_visible():
			out.append(hud.hq_alarm.bar_rect().grow_side(SIDE_TOP, 16.0))
	var hints := ui.get_node_or_null("HintOverlay") as HintOverlay
	if hints != null and hints.is_showing():
		out.append(hints.panel_rect().grow(HINT_GAP))
	var rec := get_tree().get_first_node_in_group(RecordingPlayer.GROUP) as RecordingPlayer
	if rec != null and rec.is_playing():
		out.append(rec.panel_rect())
	return out

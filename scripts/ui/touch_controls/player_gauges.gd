class_name PlayerGauges
extends Control
## Joystick yanındaki oyuncu göstergeleri (A3): dayanıklılık halkası ve çanta (dolu/kapasite).
## Çanta boş ve dayanıklılık tamken gizlidir (sade HUD, KARARLAR 94).
## EventBus `player_stamina_changed`, `bag_changed` ile güncellenir. Yerleşimi
## TouchControls kurar (güvenli alana uyar). Çanta ilk kez dolmaya başlayınca bir kez kısa ipucu gösterir.

const BAG_HINT_ID := &"bag"
const BAG_HINT := "Topladıkların çantaya girer; yerleşime dönünce depoya geçer."  # i18n
const FULL_TEXT := "Çanta dolu"  # i18n

## Halka yarıçapı ve kalınlığı.
@export var ring_radius := 11.0
@export var ring_width := 3.0
## Bildirim ve ipucu süresi (sn).
@export var notice_time := 1.6
@export var hint_time := 6.0

var stamina := 1.0
var stamina_max := 1.0
var exhausted := false
var bag_total := 0
var bag_capacity := 20

var _bag_label: Label
var _notice: Label
var _notice_left := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag_label = UiStyle.make_label("", UiStyle.PAPER)
	_bag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	Hud.add_shadow(_bag_label)
	add_child(_bag_label)
	_notice = UiStyle.make_label("", UiStyle.PAPER)
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.add_theme_stylebox_override("normal", UiStyle.flat_box(Color(UiStyle.DUSK_SHADOW, 0.85), UiStyle.INK, 1, 3))
	_notice.visible = false
	add_child(_notice)
	EventBus.player_stamina_changed.connect(set_stamina)
	EventBus.bag_changed.connect(_on_bag_changed)
	_sync_from_player()
	resized.connect(_layout)
	_layout()
	_refresh_bag()

func _process(delta: float) -> void:
	if _notice_left > 0.0:
		_notice_left -= delta
		if _notice_left <= 0.0:
			_notice.visible = false

## Sahnede oyuncu varsa başlangıç değerlerini ondan alır (sinyal kaçmış olabilir).
func _sync_from_player() -> void:
	if not is_inside_tree():
		return
	var p := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)
	var st := PlayerStamina.of(p)
	if st != null:
		set_stamina(st.value, st.max_value())
	var bag := PlayerBag.of(p)
	if bag != null:
		bag_total = bag.total()
		bag_capacity = bag.capacity()

func _layout() -> void:
	var ring_box := (ring_radius + ring_width) * 2.0
	_bag_label.position = Vector2(0, ring_box + 2.0)
	_bag_label.size = Vector2(size.x, 14)
	# Uzun ipucu sarılır, kısa bildirim metin kadar yer kaplar.
	var long := _notice.text.length() > 24
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if long else TextServer.AUTOWRAP_OFF
	_notice.custom_minimum_size = Vector2(170 if long else 0, 0)
	_notice.reset_size()
	# Göstergenin sağında, üst kenara hizalı (sarılan ipucu aşağı doğru uzar; joystick ve halka kapanmaz).
	_notice.position = Vector2(size.x + 4.0, 0.0)

func set_stamina(value: float, max_value: float) -> void:
	stamina_max = maxf(max_value, 1.0)
	# Tükenince kırmızı; çeyreğe dolana kadar kırmızı kalır.
	if value <= 0.0:
		exhausted = true
	elif value >= stamina_max * 0.25:
		exhausted = false
	stamina = clampf(value, 0.0, stamina_max)
	_refresh_bag()

## Göstergenin söyleyecek bir şeyi var mı: çantada yük var ya da dayanıklılık eksik.
func is_shown() -> bool:
	return bag_total > 0 or stamina_ratio() < 0.999

func stamina_ratio() -> float:
	return stamina / stamina_max

func bag_text() -> String:
	return "%d/%d" % [bag_total, bag_capacity]

func is_bag_full() -> bool:
	return bag_capacity > 0 and bag_total >= bag_capacity

func notice_text() -> String:
	return _notice.text if _notice != null and _notice.visible else ""

func _on_bag_changed(contents: Dictionary, capacity: int) -> void:
	var n := 0
	for k in contents:
		n += int(contents[k])
	var grew := n > bag_total
	bag_total = n
	bag_capacity = capacity
	_refresh_bag()
	if grew and is_bag_full():
		show_notice(tr(FULL_TEXT))
	elif grew and not Settings.is_hint_seen(BAG_HINT_ID) and not _is_dialogue_open():
		Settings.mark_hint_seen(BAG_HINT_ID)
		show_notice(tr(BAG_HINT), hint_time)

## Diyalog kutusu ipucunun yerinde durur: ipucu sonraki toplamaya kalır.
func _is_dialogue_open() -> bool:
	var box := get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox if is_inside_tree() else null
	return box != null and box.is_showing()

func show_notice(text: String, time := -1.0) -> void:
	_notice.text = text
	_notice.visible = true
	_notice_left = time if time > 0.0 else notice_time
	_layout()

func _refresh_bag() -> void:
	if _bag_label == null:
		return
	_bag_label.visible = bag_total > 0
	_bag_label.text = bag_text()
	var c := UiStyle.PAPER
	if is_bag_full():
		c = UiStyle.BAD
	elif bag_capacity > 0 and float(bag_total) >= float(bag_capacity) * 0.8:
		c = UiStyle.WARN
	_bag_label.add_theme_color_override("font_color", c)
	queue_redraw()

func _draw() -> void:
	if not is_shown():
		return
	var c := Vector2(size.x * 0.5, ring_radius + ring_width)
	# Dayanıklılık halkası: koyu taban + dolu yay (tepeden saat yönünde).
	draw_circle(c, ring_radius + ring_width * 0.5, Color(UiStyle.INK, 0.45))
	draw_arc(c, ring_radius, 0.0, TAU, 32, Color(UiStyle.STONE_DARK, 0.8), ring_width)
	var r := stamina_ratio()
	if r > 0.0:
		var col := UiStyle.BAD if exhausted else (UiStyle.LAMP if r < 0.999 else Color(UiStyle.GOOD, 0.8))
		draw_arc(c, ring_radius, -PI * 0.5, -PI * 0.5 + TAU * r, maxi(int(32.0 * r), 2), col, ring_width)
	# Halkanın içinde çanta simgesi (sade çizim) ve doluluk çubuğu.
	var bw := ring_radius * 0.9
	var body := Rect2(c.x - bw * 0.5, c.y - bw * 0.25, bw, bw * 0.75)
	draw_rect(body, Color(UiStyle.STONE_MID, 0.9))
	draw_arc(Vector2(c.x, body.position.y), bw * 0.25, PI, TAU, 8, Color(UiStyle.STONE_LIGHT, 0.9), 1.0)
	var fill := clampf(float(bag_total) / float(maxi(bag_capacity, 1)), 0.0, 1.0)
	if fill > 0.0:
		var h := body.size.y * fill
		var fc := UiStyle.BAD if is_bag_full() else UiStyle.BONE
		draw_rect(Rect2(body.position.x, body.end.y - h, body.size.x, h), Color(fc, 0.9))

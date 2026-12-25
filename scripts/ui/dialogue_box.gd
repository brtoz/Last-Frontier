class_name DialogueBox
extends Control
## Diyalog kutusu (GDD 15, hikâye sözleşmesi). `EventBus.dialogue_requested(DialogueData)` isteklerini
## kuyruğa alır ve sırayla gösterir. Konuşan adı + metin + portre (X1: `Portraits` eşlemesi, dosya yoksa
## renkli kare + baş harf); `choices` varsa son satırdan sonra düğmeler çıkar. Bitince
## `EventBus.dialogue_finished(id, choice)` (seçenek yoksa -1).
## - `pauses_game` (karar diyalogları): oyun duraklar (kutu PROCESS_MODE_ALWAYS), dokunmatik kontroller (kardeş
##   `TouchControls`) gizlenir, ekranın her yerine dokunmak ilerletir, `open_menu` yutulur.
## - Diğerleri oyunu ve kontrolleri kesmez: alt ortada, joystick ile emir düğmesinin arasında küçük kutu.
##   Yalnız kutuya dokununca ya da okuma süresi dolunca ilerler; süre oyun duraklıyken işlemez.

signal started(dialogue_id: StringName)
signal finished(dialogue_id: StringName, choice: int)
## Kuyruk bitti, kutu kapandı.
signal idle

const GROUP := &"dialogue_box"
const PORTRAIT_SIZE := 48.0
const PORTRAIT_COLORS: Array[Color] = [Color("c9a46a"), Color("7f93a0"), Color("b9cf7a"), Color("e8923a"), Color("a8947f"), Color("c9cdbb")]
## Bu eylemler açıkken bırakılır (dokunmatik kontrollerin bastığı).
const RELEASED_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"interact"]

@export var edge_margin := 12.0
@export var box_height := 104.0
## Oyunu durdurmayan satırın kendiliğinden geçme süresi: en az bu kadar sn, uzun satırda harf sayısı / okuma hızı + pay.
@export var auto_min_sec := 3.0
@export var auto_chars_per_sec := 16.0
@export var auto_extra_sec := 1.5
## Oyunu durdurmayan kutunun altındaki ve yanındaki kontrollerle arasındaki boşluk.
@export var compact_gap := 6.0

var _queue: Array[DialogueData] = []
var _current: DialogueData = null
var _line := 0
var _choosing := false
var _paused_by_me := false
var _hidden_controls: Control = null
## Yeni açılan kutu bu kadar kare görünmez: metin genişliği oturmadan boyu ekrandan uzun ölçülür.
var _settle_frames := 0
## Durdurmayan satırın kalan süresi (sn).
var _auto_left := 0.0

var _panel: PanelContainer
var _portrait: ColorRect
var _portrait_tex: TextureRect
var _portrait_letter: Label
var _portrait_id: StringName = &""
var _name_label: Label
var _text_label: Label
var _hint_label: Label
var _choice_box: VBoxContainer
var _choice_buttons: Array[Button] = []

func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	_build()
	EventBus.dialogue_requested.connect(_on_requested)
	EventBus.game_over.connect(func(_s: Dictionary) -> void: abort())
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(_on_box_input)
	_panel.minimum_size_changed.connect(func() -> void: _place_panel.call_deferred())
	_panel.add_theme_stylebox_override("panel", UiStyle.flat_box(Color(UiStyle.NIGHT_SHADOW, 0.96), UiStyle.STONE_MID, 1, 6))
	add_child(_panel)
	var root := VBoxContainer.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_theme_constant_override("separation", 4)
	_panel.add_child(root)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(row)
	_portrait = ColorRect.new()
	_portrait.custom_minimum_size = Vector2(PORTRAIT_SIZE, PORTRAIT_SIZE)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_portrait)
	_portrait_tex = TextureRect.new()
	_portrait_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_tex.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_portrait_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.add_child(_portrait_tex)
	_portrait_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_letter = UiStyle.make_label("", UiStyle.INK, UiStyle.TITLE_FONT_SIZE + 6)
	_portrait_letter.set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait.add_child(_portrait_letter)

	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(head)
	_name_label = UiStyle.make_label("", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	head.add_child(_name_label)
	_text_label = UiStyle.make_label("", UiStyle.PAPER, 12)
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_text_label)
	_hint_label = UiStyle.label_t("Devam için dokun ▼", UiStyle.STONE_LIGHT)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_hint_label)

	_choice_box = VBoxContainer.new()
	_choice_box.add_theme_constant_override("separation", 3)
	root.add_child(_choice_box)

func layout() -> void:
	var span := _span()
	_panel.custom_minimum_size = Vector2(span.y - span.x, box_height if is_blocking() or _current == null else 0.0)
	_place_panel()

## Kutunun ekrandaki sol ve sağ kenarı. Oyunu durdurmayan kutu göstergelerle emir düğmesinin arasına girer.
func _span() -> Vector2:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	if is_blocking() or _current == null:
		var w := minf(vp.x - ins.x - ins.z - edge_margin * 2.0, 560.0)
		return Vector2((vp.x - w) * 0.5, (vp.x + w) * 0.5)
	var tc := _touch_controls() as TouchControls
	if tc == null:
		return Vector2(ins.x + edge_margin, vp.x - ins.z - edge_margin)
	return Vector2(tc.gauges.position.x + tc.gauges.size.x + compact_gap, tc.order_button.position.x - compact_gap)

## Panel yüksekliği içeriğe göre değişir (seçenekler, uzun satır); alt kenara yaslı tutulur.
func _place_panel() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	_panel.size = Vector2(_panel.custom_minimum_size.x, 0)
	_panel.reset_size()
	var gap := edge_margin if is_blocking() else compact_gap
	_panel.position = Vector2(roundf(_span().x), vp.y - ins.w - gap - _panel.size.y)

# --- Kuyruk ---
func _on_requested(d: Resource) -> void:
	var dd := d as DialogueData
	if dd == null:
		return
	_queue.append(dd)
	_show_next()

func is_busy() -> bool:
	return _current != null or not _queue.is_empty()

func is_showing() -> bool:
	return _current != null

## Açık diyalog oyunu ve kontrolleri durduruyor mu.
func is_blocking() -> bool:
	return _current != null and _current.pauses_game

func queue_size() -> int:
	return _queue.size()

func current_id() -> StringName:
	return _current.id if _current != null else &""

func _show_next() -> void:
	if _current != null:
		return
	if _queue.is_empty():
		_close()
		return
	_current = _queue.pop_front()
	_line = 0
	_choosing = false
	if _current.lines.is_empty() and _current.choices.is_empty():
		# Gösterecek bir şey yok: bekleyen akışlar takılmasın diye hemen bitir.
		_finish(-1)
		return
	started.emit(_current.id)
	visible = true
	_panel.visible = true
	_settle_frames = 2
	_panel.modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP if is_blocking() else Control.MOUSE_FILTER_IGNORE
	_set_controls_hidden(is_blocking())
	_update_pause()
	layout()
	if _current.lines.is_empty():
		_enter_choices()
	else:
		_show_line()

func _show_line() -> void:
	var line: Dictionary = _current.lines[_line]
	var speaker := String(line.get("speaker", ""))
	# Y1: konuşan adı ve satır ekrana basılırken çevrilir (portre özgün addan seçilir).
	_name_label.text = tr(speaker)
	_name_label.visible = speaker != ""
	_portrait.visible = speaker != ""
	_portrait_id = Portraits.id_for(speaker)
	if speaker != "":
		var tex := Portraits.texture(_portrait_id)
		_portrait_tex.texture = tex
		_portrait_tex.visible = tex != null
		_portrait.color = Color.TRANSPARENT if tex != null else PORTRAIT_COLORS[absi(speaker.hash()) % PORTRAIT_COLORS.size()]
		_portrait_letter.text = "" if tex != null else speaker.substr(0, 1).to_upper()
	_text_label.text = tr(String(line.get("text", "")))
	_text_label.add_theme_color_override("font_color", UiStyle.PAPER if speaker != "" else UiStyle.BONE)
	_clear_choices()
	_auto_left = maxf(auto_min_sec, _text_label.text.length() / maxf(auto_chars_per_sec, 1.0) + auto_extra_sec)
	var last := _line >= _current.lines.size() - 1
	_hint_label.visible = not (last and not _current.choices.is_empty())
	UiStyle.set_key(_hint_label, "Devam için dokun ▼" if not last or _current.choices.is_empty() else "")
	_place_panel.call_deferred()

## Y1: dil değişince açık satır ve seçenekler yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if _current != null and not _choosing and _line < _current.lines.size():
			var line: Dictionary = _current.lines[_line]
			_name_label.text = tr(String(line.get("speaker", "")))
			_text_label.text = tr(String(line.get("text", "")))
		_place_panel.call_deferred()

## Oyunu durdurmayan satır okuma süresi dolunca geçer. Oyun duraklıyken (menü, ara sahne) kutu gizlenir, bekler.
func _process(delta: float) -> void:
	if _settle_frames > 0:
		_settle_frames -= 1
		if _settle_frames == 0:
			_panel.modulate.a = 1.0
	if _current == null or is_blocking():
		return
	_panel.visible = not get_tree().paused
	if _choosing or get_tree().paused:
		return
	_auto_left -= delta
	if _auto_left <= 0.0:
		advance()

## Mevcut satırdan ilerler: sonraki satır, seçenekler ya da bitiş. Dokunma/klavye bunu çağırır.
func advance() -> void:
	if _current == null or _choosing:
		return
	if _line < _current.lines.size() - 1:
		_line += 1
		_show_line()
	elif not _current.choices.is_empty():
		_enter_choices()
	else:
		_finish(-1)

func _enter_choices() -> void:
	_choosing = true
	_hint_label.visible = false
	_clear_choices()
	for i in _current.choices.size():
		var b := UiStyle.button_t(_current.choices[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(choose.bind(i))
		_choice_box.add_child(b)
		_choice_buttons.append(b)
	_place_panel.call_deferred()

## Seçenek düğmesi ya da test: seçimi bitirir.
func choose(index: int) -> void:
	if _current == null or not _choosing:
		return
	if index < 0 or index >= _current.choices.size():
		return
	_finish(index)

func _clear_choices() -> void:
	for b in _choice_buttons:
		_choice_box.remove_child(b)
		b.queue_free()
	_choice_buttons.clear()

func _finish(choice: int) -> void:
	var id := _current.id
	_current = null
	_choosing = false
	_clear_choices()
	finished.emit(id, choice)
	EventBus.dialogue_finished.emit(id, choice)
	# Bitiş işleyicileri yeni diyalog isteyebilir; _show_next tekrar girişe dayanıklıdır.
	_show_next()

func _close() -> void:
	visible = false
	_set_controls_hidden(false)
	_update_pause()
	idle.emit()

## Oyun bitince (ya da test) kuyruğu ve açık diyaloğu `dialogue_finished` yaymadan bırakır.
func abort() -> void:
	_queue.clear()
	_current = null
	_choosing = false
	_clear_choices()
	visible = false
	_set_controls_hidden(false)
	_paused_by_me = false

# --- Duraklatma ve kontroller ---
func _update_pause() -> void:
	var want := is_blocking()
	if want:
		get_tree().paused = true
		_paused_by_me = true
	elif _paused_by_me:
		_paused_by_me = false
		if not GameState.is_game_over and not _menu_open():
			get_tree().paused = false

func _menu_open() -> bool:
	var menu := get_parent().get_node_or_null("ManagementMenu") if get_parent() != null else null
	return menu is ManagementMenu and (menu as ManagementMenu).is_open()

func _touch_controls() -> Control:
	return get_parent().get_node_or_null("TouchControls") as Control if get_parent() != null else null

func _set_controls_hidden(hide_it: bool) -> void:
	if hide_it:
		if _hidden_controls != null:
			return
		var tc := _touch_controls()
		if tc != null and tc.visible:
			_hidden_controls = tc
			_hidden_controls.visible = false
		for a in RELEASED_ACTIONS:
			Input.action_release(a)
	elif _hidden_controls != null:
		if is_instance_valid(_hidden_controls):
			_hidden_controls.visible = true
		_hidden_controls = null

func controls_hidden() -> bool:
	return _hidden_controls != null

# --- Girdi ---
## Duraklatan diyalogda ekranın boş yeri de kutu sayılır.
func _gui_input(event: InputEvent) -> void:
	_on_box_input(event)

## Dokunuşun yanında Godot aynı yere bir de fare basışı yollar (masaüstünde tersi): yalnız dokunuş sayılır, yoksa
## bir dokunuş iki satır geçerdi.
func _on_box_input(event: InputEvent) -> void:
	if _current == null:
		return
	if event is InputEventScreenTouch and event.pressed:
		advance()
		accept_event()
	elif event is InputEventMouseButton:
		accept_event()

func _input(event: InputEvent) -> void:
	if not is_blocking():
		return
	# Karar sırasında yönetim ekranı açılmaz (oyun duraklıyken menü kapanınca devam ettirirdi).
	if event.is_action(&"open_menu"):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"interact") and not _choosing:
		advance()
		get_viewport().set_input_as_handled()

# --- Testler için ---
func speaker_text() -> String:
	return _name_label.text

## Gösterilen portre kimliği (anlatıcıda &"").
func portrait_id() -> StringName:
	return _portrait_id

func portrait_texture() -> Texture2D:
	return _portrait_tex.texture if _portrait_tex.visible else null

func body_text() -> String:
	return _text_label.text

func choice_count() -> int:
	return _choice_buttons.size()

func choice_button(index: int) -> Button:
	return _choice_buttons[index]

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

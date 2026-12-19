class_name CutsceneGallery
extends Control
## Ara sahneleri tekrar izleme listesi (B2). Sahne: scenes/story/cutscene_gallery.tscn; ana menü açar.
## Yalnız en az bir kez görülen sahneler (CutsceneLibrary.unlocked) listelenir. Tekrar izleme bayrak yazmaz.

signal closed

var library: CutsceneLibrary
var player: CutscenePlayer
var _panel: PanelContainer
var _title: Label
var _list: VBoxContainer
var _empty: Label
var _back: Button
var _buttons: Array[Button] = []

## Ana menü düğmesinin metni (çeviri anahtarı: kütüphane başlığı).
static func menu_label() -> String:
	var lib := CutsceneLibrary.get_default()
	return lib.title if lib != null else ""

## Tekrar izlenecek en az bir sahne var mı.
static func has_items() -> bool:
	var lib := CutsceneLibrary.get_default()
	return lib != null and not lib.unlocked().is_empty()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if library == null:
		library = CutsceneLibrary.get_default()
	var dim := ColorRect.new()
	dim.color = Color(UiStyle.INK, 0.85)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.frame_box(8))
	add_child(_panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_panel.add_child(v)
	_title = UiStyle.make_label("", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(240, 150)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)
	_empty = UiStyle.make_label("", UiStyle.STONE_LIGHT)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.custom_minimum_size = Vector2(230, 0)
	_list.add_child(_empty)
	_back = UiStyle.button_t("Geri", 120)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(close)
	v.add_child(_back)
	player = (load("res://scenes/story/cutscene_player.tscn") as PackedScene).instantiate() as CutscenePlayer
	add_child(player)
	visible = false
	get_viewport().size_changed.connect(_layout)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if visible:
			refresh()

func open() -> void:
	visible = true
	refresh()

func close() -> void:
	if player.is_playing():
		player.skip()
	visible = false
	closed.emit()

func is_open() -> bool:
	return visible

func refresh() -> void:
	for b in _buttons:
		_list.remove_child(b)
		b.queue_free()
	_buttons.clear()
	_title.text = tr(library.title) if library != null else ""
	var items: Array[CutsceneData] = library.unlocked() if library != null else ([] as Array[CutsceneData])
	_empty.visible = items.is_empty()
	_empty.text = tr(library.description) if library != null else ""
	for d in items:
		var b := UiStyle.make_button(tr(d.title), 230)
		b.pressed.connect(play.bind(d.id))
		_list.add_child(b)
		_buttons.append(b)
	_layout.call_deferred()

func play(id: StringName) -> bool:
	var d := library.get_cutscene(id) if library != null else null
	return d != null and player.play(d, true)

## Geri tuşu: önce oynayan sahneyi geçer, sonra listeyi kapatır.
func handle_back() -> void:
	if player.is_playing():
		player.skip()
	else:
		close()

func _layout() -> void:
	var vp := get_viewport_rect().size
	_panel.reset_size()
	_panel.position = ((vp - _panel.size) * 0.5).round()

# --- Testler için ---
func item_count() -> int:
	return _buttons.size()

func item_button(i: int) -> Button:
	return _buttons[i]

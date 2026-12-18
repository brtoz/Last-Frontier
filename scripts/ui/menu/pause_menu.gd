class_name PauseMenu
extends Control
## Duraklatma menüsü (GDD 15.5): Devam, Ayarlar, Kaydet ve Ana Menü. Açıkken oyun duraklar.
## Yönetim ekranındaki "Duraklat" düğmesi (`EventBus.pause_menu_requested`) ve Android yaşam döngüsü
## (`App`) açar. Oyunu başka bir pencere zaten duraklatmışsa kapanınca duraklatmayı bozmaz.

signal opened
signal closed

const GROUP := &"pause_menu"

@export var edge_margin := MenuLayout.DEFAULT_MARGIN

var _open := false
var _paused_by_me := false
var _dim: ColorRect
var _panel: PanelContainer
var _resume_button: Button
var _settings_button: Button
var _menu_button: Button
var _status: Label
var _settings: SettingsScreen

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	add_to_group(GROUP)
	_build()
	EventBus.pause_menu_requested.connect(open)
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.75)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.flat_box(UiStyle.DUSK_SHADOW, UiStyle.INK, 1, 10))
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	_panel.add_child(col)
	var title := UiStyle.make_label("Duraklatıldı", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	_resume_button = _button(col, "Devam", close)
	_settings_button = _button(col, "Ayarlar", func() -> void: _settings.open())
	_menu_button = _button(col, "Kaydet ve Ana Menü", _on_main_menu_pressed)
	_status = UiStyle.make_label("", UiStyle.WARN)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_status)
	_settings = (load("res://scenes/ui/menu/settings_screen.tscn") as PackedScene).instantiate() as SettingsScreen
	add_child(_settings)

func _button(parent: Control, text: String, handler: Callable) -> Button:
	var b := UiStyle.make_button(text, 180)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(handler)
	parent.add_child(b)
	return b

func layout() -> void:
	var vp := get_viewport_rect().size
	var area := MenuLayout.content_rect(vp, UiStyle.safe_insets(vp), edge_margin)
	_panel.reset_size()
	var r := MenuLayout.centered(area, _panel.get_combined_minimum_size())
	_panel.position = r.position
	_panel.size = r.size

# --- Aç/kapa ---
func is_open() -> bool:
	return _open

func toggle() -> void:
	if _open:
		close()
	else:
		open()

func open() -> void:
	if _open or GameState.is_game_over:
		return
	_open = true
	visible = true
	_status.text = ""
	layout.call_deferred()
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true
	opened.emit()

func close() -> void:
	if not _open:
		return
	_settings.close()
	_open = false
	visible = false
	if _paused_by_me:
		_paused_by_me = false
		if not GameState.is_game_over:
			get_tree().paused = false
	closed.emit()

func _on_main_menu_pressed() -> void:
	if not SaveManager.save_game():
		_status.text = "Kaydedilemedi"
		return
	_open = false
	visible = false
	_paused_by_me = false
	App.go_main_menu()

# --- Test/dış erişim ---
func resume_button() -> Button:
	return _resume_button

func settings_button() -> Button:
	return _settings_button

func main_menu_button() -> Button:
	return _menu_button

func settings_screen() -> SettingsScreen:
	return _settings

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

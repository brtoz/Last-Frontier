class_name SettingsScreen
extends Control
## Ayarlar ekranı (GDD 15.5): denetimler `SettingsForm`'dadır.
## Ana menüden ve duraklatma menüsünden açılır. Duraklı oyunda da çalışır (PROCESS_MODE_ALWAYS).

signal closed

const GROUP := &"settings_screen"
const MAX_PANEL_WIDTH := 480.0

@export var edge_margin := MenuLayout.DEFAULT_MARGIN

var _open := false
var _dim: ColorRect
var _panel: PanelContainer
var _form: SettingsForm
var _back_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	add_to_group(GROUP)
	_build()
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.8)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.frame_box(8))
	add_child(_panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	_panel.add_child(root)

	var title := UiStyle.label_t("Ayarlar", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	_form = SettingsForm.new()
	root.add_child(_form)

	_back_button = UiStyle.button_t("Geri", 120)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(close)
	root.add_child(_back_button)

func layout() -> void:
	var vp := get_viewport_rect().size
	var area := MenuLayout.content_rect(vp, UiStyle.safe_insets(vp), edge_margin)
	_panel.custom_minimum_size = Vector2(minf(area.size.x, MAX_PANEL_WIDTH), 0)
	_panel.reset_size()
	var r := MenuLayout.centered(area, _panel.size)
	_panel.position = r.position
	_panel.size = r.size

# --- Aç/kapa ---
func is_open() -> bool:
	return _open

func open() -> void:
	if _open:
		return
	_open = true
	visible = true
	_form.clear_hint()
	_form.refresh()
	layout.call_deferred()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()

## Y1: dil değişince sabit metinler yeniden çevrilir, yerleşim yeni metin genişliğine göre kurulur.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		_form.retranslate()
		layout.call_deferred()

# --- Test/dış erişim ---
func form() -> SettingsForm:
	return _form

func back_button() -> Button:
	return _back_button

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

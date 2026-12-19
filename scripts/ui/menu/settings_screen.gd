class_name SettingsScreen
extends Control
## Ayarlar ekranı (GDD 15.5): Ana ses, Müzik, Efekt, Ortam, Arayüz kaydırıcıları, grafik kalitesi, FPS sınırı,
## ipucu sıfırlama. `Settings` API'sini kullanır; her değişiklik anında uygulanır ve kaydedilir.
## Ana menüden ve duraklatma menüsünden açılır. Duraklı oyunda da çalışır (PROCESS_MODE_ALWAYS).

signal closed

const GROUP := &"settings_screen"
## Kanal → ekranda görünen ad (sıra ekrandaki sıradır).
const VOLUME_ROWS: Array = [
	[&"Master", "Ana ses"],  # i18n
	[&"Music", "Müzik"],  # i18n
	[&"SFX", "Efekt"],  # i18n
	[&"Ambience", "Ortam"],  # i18n
	[&"UI", "Arayüz"],  # i18n
]
const QUALITY_NAMES: Array[String] = ["Düşük", "Orta", "Yüksek"]  # i18n
const FPS_OPTIONS: Array[int] = [30, 60]
## Y1: dil seçenekleri (Settings.LANGUAGES sırasıyla). Dil adları kendi dilinde yazılır, çevrilmez.
const LANGUAGE_NAMES := {"tr": "Türkçe", "en": "English"}
const LANGUAGE_TITLE := "Dil / Language"
const MAX_PANEL_WIDTH := 480.0
const SLIDER_STEP := 0.05

@export var edge_margin := MenuLayout.DEFAULT_MARGIN

var _open := false
var _dim: ColorRect
var _panel: PanelContainer
var _sliders: Dictionary = {}
var _value_labels: Dictionary = {}
var _quality_buttons: Array[Button] = []
var _fps_buttons: Array[Button] = []
var _lang_buttons: Array[Button] = []
var _hint_button: Button
var _hint_label: Label
var _back_button: Button
var _syncing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	add_to_group(GROUP)
	_build()
	EventBus.settings_changed.connect(refresh)
	get_viewport().size_changed.connect(layout)
	visible = false
	refresh()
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

	# Alçak ekranlarda (360 px) sığması için iki sütun: solda ses, sağda grafik ve diğerleri.
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	root.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 2)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)

	for row: Array in VOLUME_ROWS:
		var bus: StringName = row[0]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		left.add_child(h)
		var name_l := UiStyle.label_t(row[1], UiStyle.PAPER)
		name_l.custom_minimum_size = Vector2(52, 0)
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(name_l)
		var s := HSlider.new()
		s.min_value = 0.0
		s.max_value = 1.0
		s.step = SLIDER_STEP
		s.custom_minimum_size = Vector2(60, UiStyle.MIN_BUTTON_HEIGHT)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.focus_mode = Control.FOCUS_NONE
		s.value_changed.connect(_on_slider_changed.bind(bus))
		h.add_child(s)
		var v := UiStyle.make_label("100%", UiStyle.BONE)
		v.custom_minimum_size = Vector2(30, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(v)
		_sliders[bus] = s
		_value_labels[bus] = v

	# Y1: dil seçimi (anında uygulanır). Başlık iki dilde, dil adları kendi dilinde.
	right.add_child(UiStyle.make_label(LANGUAGE_TITLE, UiStyle.BONE))
	var lang_names: Array[String] = []
	for lang in Settings.LANGUAGES:
		lang_names.append(String(LANGUAGE_NAMES.get(lang, lang)))
	right.add_child(_choice_row(lang_names, _lang_buttons, _on_language_pressed, false))
	right.add_child(UiStyle.label_t("Grafik kalitesi", UiStyle.BONE))
	right.add_child(_choice_row(QUALITY_NAMES, _quality_buttons, _on_quality_pressed))
	right.add_child(UiStyle.label_t("FPS sınırı", UiStyle.BONE))
	var fps_names: Array[String] = []
	for f in FPS_OPTIONS:
		fps_names.append("%d" % f)
	right.add_child(_choice_row(fps_names, _fps_buttons, _on_fps_pressed, false))
	_hint_button = UiStyle.button_t("İpuçlarını sıfırla")
	_hint_button.pressed.connect(_on_hint_reset_pressed)
	right.add_child(_hint_button)
	_hint_label = UiStyle.make_label("", UiStyle.WARN)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_hint_label)

	_back_button = UiStyle.button_t("Geri", 120)
	_back_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_button.pressed.connect(close)
	root.add_child(_back_button)

func _choice_row(names: Array[String], store: Array[Button], handler: Callable, translate := true) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 4)
	var group := ButtonGroup.new()
	for i in names.size():
		var b := UiStyle.button_t(names[i]) if translate else UiStyle.make_button(names[i])
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(handler.bind(i))
		h.add_child(b)
		store.append(b)
	return h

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
	_hint_label.text = ""
	refresh()
	layout.call_deferred()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	closed.emit()

# --- Değerler ---
## Ekrandaki denetimleri `Settings` değerlerine eşitler (sinyal yaymadan).
func refresh() -> void:
	_syncing = true
	for bus: StringName in _sliders:
		var v := Settings.get_volume(bus)
		(_sliders[bus] as HSlider).value = v
		(_value_labels[bus] as Label).text = "%d%%" % int(round(v * 100.0))
	for i in _quality_buttons.size():
		_quality_buttons[i].set_pressed_no_signal(int(Settings.quality) == i)
	for i in _fps_buttons.size():
		_fps_buttons[i].set_pressed_no_signal(Settings.fps_limit == FPS_OPTIONS[i])
	for i in _lang_buttons.size():
		_lang_buttons[i].set_pressed_no_signal(Settings.language == Settings.LANGUAGES[i])
	_syncing = false

func _on_slider_changed(value: float, bus: StringName) -> void:
	if _syncing:
		return
	Settings.set_volume(bus, value)

func _on_quality_pressed(index: int) -> void:
	Settings.set_quality(index)

func _on_fps_pressed(index: int) -> void:
	Settings.set_fps_limit(FPS_OPTIONS[index])

func _on_language_pressed(index: int) -> void:
	Settings.set_language(Settings.LANGUAGES[index])

## Y1: dil değişince sabit metinler yeniden çevrilir, yerleşim yeni metin genişliğine göre kurulur.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if _hint_label.text != "":
			_hint_label.text = tr("Sıfırlandı")
		refresh()
		layout.call_deferred()

func _on_hint_reset_pressed() -> void:
	HintStore.reset()
	_hint_label.text = tr("Sıfırlandı")

# --- Test/dış erişim ---
func slider(bus: StringName) -> HSlider:
	return _sliders.get(bus)

func quality_button(index: int) -> Button:
	return _quality_buttons[index]

func fps_button(fps: int) -> Button:
	return _fps_buttons[FPS_OPTIONS.find(fps)]

func hint_reset_button() -> Button:
	return _hint_button

func language_button(lang: String) -> Button:
	return _lang_buttons[Settings.LANGUAGES.find(lang)]

func back_button() -> Button:
	return _back_button

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

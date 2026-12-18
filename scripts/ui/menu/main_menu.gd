class_name MainMenu
extends Control
## Ana menü (GDD 15.1): başlık, Devam (kayıt varsa), Yeni Oyun (kayıt varsa onay sorar ve kaydı siler),
## Ayarlar, Çıkış (onaylı). Arka plan yer tutucu gece atmosferi. Oyuna geçişi `App` yapar.

const GROUP := &"main_menu"
const FLICKER_PERIOD := 1.7

@export var edge_margin := MenuLayout.DEFAULT_MARGIN

enum Confirm { NONE, NEW_GAME, QUIT }

var _bg: Control
var _lamp: ColorRect
var _fog: Array[ColorRect] = []
var _panel: VBoxContainer
var _continue_button: Button
var _new_button: Button
var _settings_button: Button
var _quit_button: Button
var _confirm_box: PanelContainer
var _confirm_label: Label
var _confirm_yes: Button
var _confirm_no: Button
var _confirm := Confirm.NONE
var _settings: SettingsScreen
var _time := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	add_to_group(GROUP)
	_build()
	get_viewport().size_changed.connect(layout)
	layout()
	refresh()
	AudioManager.set_music(&"menu")

func _build() -> void:
	_bg = Control.new()
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_background()

	_panel = VBoxContainer.new()
	_panel.add_theme_constant_override("separation", 6)
	add_child(_panel)
	var title := UiStyle.make_label("SON SINIR", UiStyle.LAMP, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(title)
	var sub := UiStyle.make_label("Gece bastırmadan üssü ayakta tut.", UiStyle.BONE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(sub)
	_panel.add_child(_spacer(10))
	_continue_button = _menu_button("Devam", _on_continue_pressed)
	_new_button = _menu_button("Yeni Oyun", _on_new_pressed)
	_settings_button = _menu_button("Ayarlar", _on_settings_pressed)
	_quit_button = _menu_button("Çıkış", _on_quit_pressed)

	_confirm_box = PanelContainer.new()
	_confirm_box.add_theme_stylebox_override("panel", UiStyle.flat_box(UiStyle.DUSK_SHADOW, UiStyle.LAMP, 1, 8))
	_confirm_box.visible = false
	add_child(_confirm_box)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	_confirm_box.add_child(cv)
	_confirm_label = UiStyle.make_label("", UiStyle.PAPER)
	_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_label.custom_minimum_size = Vector2(220, 0)
	cv.add_child(_confirm_label)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	cv.add_child(ch)
	_confirm_yes = UiStyle.make_button("Evet", 100)
	_confirm_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_yes.pressed.connect(_on_confirm_yes)
	ch.add_child(_confirm_yes)
	_confirm_no = UiStyle.make_button("Vazgeç", 100)
	_confirm_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_no.pressed.connect(cancel_confirm)
	ch.add_child(_confirm_no)

	_settings = (load("res://scenes/ui/menu/settings_screen.tscn") as PackedScene).instantiate() as SettingsScreen
	add_child(_settings)

func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _menu_button(text: String, handler: Callable) -> Button:
	var b := UiStyle.make_button(text, 160)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(handler)
	_panel.add_child(b)
	return b

## Yer tutucu atmosfer: gece gökyüzü, ay, yıkık siluetler, titreyen lamba, kayan sis.
func _build_background() -> void:
	var sky := ColorRect.new()
	sky.color = UiStyle.NIGHT_SHADOW
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var moon := ColorRect.new()
	moon.color = Color(UiStyle.MOON, 0.9)
	moon.size = Vector2(28, 28)
	moon.position = Vector2(500, 36)
	moon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(moon)
	var heights := [60.0, 100.0, 48.0, 84.0, 120.0, 56.0, 92.0, 70.0]
	for i in heights.size():
		var b := ColorRect.new()
		b.color = UiStyle.INK
		b.size = Vector2(72, heights[i])
		b.position = Vector2(i * 78.0 - 10.0, 300.0 - heights[i])
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg.add_child(b)
	var ground := ColorRect.new()
	ground.color = Color("120f1a")
	ground.size = Vector2(1400, 80)
	ground.position = Vector2(-300, 300)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(ground)
	_lamp = ColorRect.new()
	_lamp.color = UiStyle.LAMP
	_lamp.size = Vector2(6, 6)
	_lamp.position = Vector2(96, 276)
	_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(_lamp)
	for i in 3:
		var f := ColorRect.new()
		f.color = Color(UiStyle.STONE_LIGHT, 0.08)
		f.size = Vector2(260, 22)
		f.position = Vector2(i * 240.0 - 120.0, 250.0 + i * 14.0)
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bg.add_child(f)
		_fog.append(f)

func _process(delta: float) -> void:
	_time += delta
	_lamp.modulate.a = 0.75 + 0.25 * sin(_time * TAU / FLICKER_PERIOD) * sin(_time * 7.3)
	for i in _fog.size():
		_fog[i].position.x += delta * (6.0 + i * 3.0)
		if _fog[i].position.x > 700.0:
			_fog[i].position.x = -280.0

func layout() -> void:
	var vp := get_viewport_rect().size
	var area := MenuLayout.content_rect(vp, UiStyle.safe_insets(vp), edge_margin)
	_panel.reset_size()
	var r := MenuLayout.centered(area, _panel.get_combined_minimum_size())
	_panel.position = r.position
	_panel.size = r.size
	_confirm_box.reset_size()
	var cr := MenuLayout.centered(area, _confirm_box.size)
	_confirm_box.position = cr.position

## Kayıt durumuna göre Devam düğmesini gösterir/gizler.
func refresh() -> void:
	_continue_button.visible = SaveManager.has_save()
	layout.call_deferred()

# --- Düğmeler ---
func _on_continue_pressed() -> void:
	App.continue_game()

func _on_new_pressed() -> void:
	if SaveManager.has_save():
		_ask(Confirm.NEW_GAME, "Mevcut kayıt silinecek.\nYeni oyun başlatılsın mı?")
	else:
		App.start_new_game()

func _on_settings_pressed() -> void:
	_settings.open()

func _on_quit_pressed() -> void:
	_ask(Confirm.QUIT, "Oyundan çıkılsın mı?")

func _ask(kind: Confirm, text: String) -> void:
	_confirm = kind
	_confirm_label.text = text
	_confirm_box.visible = true
	layout.call_deferred()

func _on_confirm_yes() -> void:
	var kind := _confirm
	cancel_confirm()
	if kind == Confirm.NEW_GAME:
		App.start_new_game()
	elif kind == Confirm.QUIT:
		App.quit_game()

func cancel_confirm() -> void:
	_confirm = Confirm.NONE
	_confirm_box.visible = false

func is_confirming() -> bool:
	return _confirm != Confirm.NONE

## Geri tuşu: önce açık ayarlar/onay penceresini kapatır, yoksa çıkış onayı sorar.
## Dönüş: yapılan işin adı (App ve testler için).
func handle_back() -> StringName:
	if _settings.is_open():
		_settings.close()
		return &"closed_settings"
	if is_confirming():
		cancel_confirm()
		return &"closed_confirm"
	_on_quit_pressed()
	return &"quit_prompt"

# --- Test/dış erişim ---
func continue_button() -> Button:
	return _continue_button

func new_game_button() -> Button:
	return _new_button

func settings_button() -> Button:
	return _settings_button

func quit_button() -> Button:
	return _quit_button

func confirm_yes_button() -> Button:
	return _confirm_yes

func confirm_no_button() -> Button:
	return _confirm_no

func confirm_visible() -> bool:
	return _confirm_box.visible

func settings_screen() -> SettingsScreen:
	return _settings

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

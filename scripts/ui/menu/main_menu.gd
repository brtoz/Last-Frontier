class_name MainMenu
extends Control
## Ana menü (GDD 15.1): başlık, Devam (kayıt varsa), Yeni Oyun (kayıt varsa onay sorar ve kaydı siler),
## Ayarlar, Çıkış (onaylı). Arka plan dünyanın kendi çizimlerinden kurulu gece sahnesi (`assets/ui/menu_bg.png`, 1024x360, 1x, ortalanır;
## geniş ekranda yatay döşenir, uzun ekranda üst gökyüzü/alt zemin rengiyle doldurulur), başlık piksel yazı
## (`assets/ui/title.png`, 2x). Dosyalar yoksa eski yer tutucu atmosfer çizilir. Oyuna geçişi `App` yapar.

const GROUP := &"main_menu"
const FLICKER_PERIOD := 1.7
const BG_PATH := "res://assets/ui/menu_bg.png"
const TITLE_PATH := "res://assets/ui/title.png"
const BG_SIZE := Vector2(1024, 360)
## Menü sahnesinde kamp ateşinin yeri (görsel koordinatı) ve kenar dolgu renkleri.
const FIRE_POS := Vector2(512, 314)
const FIRE_LIGHT := "res://assets/environment/ortak/ortam/isik_yer.png"
const SKY_FILL := Color("081020")
const GROUND_FILL := Color("080408")
const TITLE_SCALE := 2

@export var edge_margin := MenuLayout.DEFAULT_MARGIN

enum Confirm { NONE, NEW_GAME, QUIT }

var _bg: Control
var _bg_tex: TextureRect
var _bg_ground: ColorRect
var _title_tex: TextureRect
var _bg_origin := Vector2.ZERO
var _lamp: Control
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
## B2: ara sahneleri tekrar izleme (yalnız en az biri görüldüyse görünür).
var _cutscenes_button: Button
var _gallery: CutsceneGallery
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
	var title_img: Texture2D = load(TITLE_PATH) if ResourceLoader.exists(TITLE_PATH) else null
	if title_img != null:
		_title_tex = TextureRect.new()
		_title_tex.texture = title_img
		_title_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_title_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_title_tex.stretch_mode = TextureRect.STRETCH_SCALE
		_title_tex.custom_minimum_size = title_img.get_size() * TITLE_SCALE
		_title_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_title_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(_title_tex)
	else:
		var title := UiStyle.make_label("SON SINIR", UiStyle.LAMP, 28)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_panel.add_child(title)
	var sub := UiStyle.label_t("Gece bastırmadan üssü ayakta tut.", UiStyle.BONE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel.add_child(sub)
	_panel.add_child(_spacer(10))
	_continue_button = _menu_button("Devam", _on_continue_pressed)  # i18n
	_new_button = _menu_button("Yeni Oyun", _on_new_pressed)  # i18n
	_settings_button = _menu_button("Ayarlar", _on_settings_pressed)  # i18n
	_cutscenes_button = _menu_button(CutsceneGallery.menu_label(), func() -> void: _gallery.open())
	_quit_button = _menu_button("Çıkış", _on_quit_pressed)  # i18n

	_confirm_box = PanelContainer.new()
	_confirm_box.add_theme_stylebox_override("panel", UiStyle.frame_box(8))
	_confirm_box.visible = false
	add_child(_confirm_box)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	_confirm_box.add_child(cv)
	_confirm_label = UiStyle.label_t("", UiStyle.PAPER)
	_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_label.custom_minimum_size = Vector2(220, 0)
	cv.add_child(_confirm_label)
	var ch := HBoxContainer.new()
	ch.add_theme_constant_override("separation", 8)
	cv.add_child(ch)
	_confirm_yes = UiStyle.button_t("Evet", 100)
	_confirm_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_yes.pressed.connect(_on_confirm_yes)
	ch.add_child(_confirm_yes)
	_confirm_no = UiStyle.button_t("Vazgeç", 100)
	_confirm_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_no.pressed.connect(cancel_confirm)
	ch.add_child(_confirm_no)

	_settings = (load("res://scenes/ui/menu/settings_screen.tscn") as PackedScene).instantiate() as SettingsScreen
	add_child(_settings)
	_gallery = (load("res://scenes/story/cutscene_gallery.tscn") as PackedScene).instantiate() as CutsceneGallery
	add_child(_gallery)

func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _menu_button(text: String, handler: Callable) -> Button:
	var b := UiStyle.button_t(text, 160)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(handler)
	_panel.add_child(b)
	return b

func _build_background() -> void:
	var tex: Texture2D = load(BG_PATH) if ResourceLoader.exists(BG_PATH) else null
	if tex == null:
		_build_placeholder_background()
		return
	var sky := ColorRect.new()
	sky.color = SKY_FILL
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(sky)
	sky.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_ground = ColorRect.new()
	_bg_ground.color = GROUND_FILL
	_bg_ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(_bg_ground)
	_bg_tex = TextureRect.new()
	_bg_tex.texture = tex
	_bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_bg_tex.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_TILE
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(_bg_tex)
	# Kamp ateşinin titreyen ışığı (yarı saydamlık kodda, modulate ile)
	var pool := TextureRect.new()
	pool.texture = load(FIRE_LIGHT)
	pool.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pool.self_modulate = Color(0.79, 0.47, 0.18, 0.8)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	pool.material = add
	pool.size = pool.texture.get_size()
	_lamp = pool
	_lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.add_child(_lamp)
	_layout_background()

## Menü sahnesini 1x ölçekle ortalar: yatayda döşer, dikeyde fazlalığı gökyüzü/zemin rengiyle doldurur.
func _layout_background() -> void:
	if _bg_tex == null:
		return
	var vp := get_viewport_rect().size
	var origin := ((vp - BG_SIZE) * 0.5).floor()
	_bg_origin = origin
	var k := ceili(maxf(origin.x, 0.0) / BG_SIZE.x)
	_bg_tex.position = Vector2(origin.x - BG_SIZE.x * k, origin.y)
	_bg_tex.size = Vector2(BG_SIZE.x * (2 * k + 1), BG_SIZE.y)
	_bg_ground.position = Vector2(0, origin.y + BG_SIZE.y - 1)
	_bg_ground.size = Vector2(vp.x, maxf(vp.y - (origin.y + BG_SIZE.y) + 1, 0.0))
	_lamp.position = origin + FIRE_POS - _lamp.size * 0.5

## Arka plan görseli ekrana tam oturuyor mu (testler için): görselin ilk karesinin konumu.
func background_origin() -> Vector2:
	return _bg_origin

func has_background_art() -> bool:
	return _bg_tex != null and _bg_tex.texture != null

func has_title_art() -> bool:
	return _title_tex != null

## Yer tutucu atmosfer (görsel dosyası yoksa): gece gökyüzü, ay, yıkık siluetler, titreyen lamba, kayan sis.
func _build_placeholder_background() -> void:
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
	var lamp := ColorRect.new()
	lamp.color = UiStyle.LAMP
	lamp.size = Vector2(6, 6)
	_lamp = lamp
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
	_layout_background()
	var area := MenuLayout.content_rect(vp, UiStyle.safe_insets(vp), edge_margin)
	_panel.reset_size()
	var r := MenuLayout.centered(area, _panel.get_combined_minimum_size())
	# Çizimli sahnede panel üste yaslanır (yerleşim ve ateş görünür kalsın).
	if _bg_tex != null:
		r.position.y = area.position.y
	_panel.position = r.position
	_panel.size = r.size
	_confirm_box.reset_size()
	var cr := MenuLayout.centered(area, _confirm_box.size)
	_confirm_box.position = cr.position

## Y1: dil değişince sabit metinler yeniden çevrilir ve yerleşim yenilenir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		layout.call_deferred()

## Kayıt durumuna göre Devam düğmesini gösterir/gizler.
func refresh() -> void:
	_continue_button.visible = SaveManager.has_save()
	_cutscenes_button.visible = CutsceneGallery.has_items()
	layout.call_deferred()

# --- Düğmeler ---
func _on_continue_pressed() -> void:
	App.continue_game()

func _on_new_pressed() -> void:
	if SaveManager.has_save():
		_ask(Confirm.NEW_GAME, "Bütün kayıtlar silinecek, elle alınan da.\nYeni oyun başlatılsın mı?")  # i18n
	else:
		App.start_new_game()

func _on_settings_pressed() -> void:
	_settings.open()

func _on_quit_pressed() -> void:
	_ask(Confirm.QUIT, "Oyundan çıkılsın mı?")  # i18n

func _ask(kind: Confirm, text: String) -> void:
	_confirm = kind
	UiStyle.set_key(_confirm_label, text)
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
	if _gallery.is_open():
		_gallery.handle_back()
		return &"closed_cutscenes"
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

func cutscenes_button() -> Button:
	return _cutscenes_button

func cutscene_gallery() -> CutsceneGallery:
	return _gallery

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

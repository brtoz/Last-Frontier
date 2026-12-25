class_name CutscenePlayer
extends CanvasLayer
## Ara sahne oynatıcı (B2, GDD 11.4). Sahne: scenes/story/cutscene_player.tscn.
## - Panolar yavaş kaydırmayla (Ken Burns; piksel sanatı bozulmasın diye tam piksel adımlarla) gösterilir,
##   metin alt bantta harf harf yazılır.
## - Dokunuş: metin yazılıyorsa tamamlar, yazıldıysa sonraki panoya geçer. Pano süresi dolunca kendiliğinden geçer.
## - "Geç" düğmesi sahneyi bitirir. Oynarken oyun duraklar; bitince yalnız kendi duraklattığını açar.
## - Sinyaller: `EventBus.cutscene_started(id)` / `cutscene_finished(id)` (tekrar izlemede de).

signal finished(cutscene_id: StringName)

const GROUP := &"cutscene_player"
## Saniyede yazılan harf.
@export var chars_per_sec := 40.0
## Okuma hızı (harf/sn): pano en az metin uzunluğu / bu kadar sn kalır (+ 1.5 sn).
@export var read_chars_per_sec := 14.0
## Panolar arası kararma (sn).
@export var fade_time := 0.35
## Alt bandın yüksekliği (sanal piksel).
@export var band_height := 64.0

var data: CutsceneData
var replay := false
var _index := -1
var _t := 0.0
var _hold := 0.0
var _playing := false
var _paused_by_me := false
var _prev_music: StringName = &""
var _fading := false

var _root: Control
var _image: TextureRect
var _placeholder: ColorRect
var _band: ColorRect
var _text: Label
var _hint: Label
var _skip: Button
var _fade: ColorRect
var _dots: Label

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	_build()
	visible = false

func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.theme = UiStyle.make_theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.gui_input.connect(_on_gui_input)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_placeholder = ColorRect.new()
	_placeholder.color = UiStyle.NIGHT_SHADOW
	_placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_placeholder)
	_placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_image = TextureRect.new()
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_SCALE
	_root.add_child(_image)
	_band = ColorRect.new()
	_band.color = Color(UiStyle.INK, 0.82)
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_band)
	_text = UiStyle.make_label("", UiStyle.PAPER, 11)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_band.add_child(_text)
	_hint = UiStyle.label_t("Devam için dokun ▼", UiStyle.STONE_LIGHT, 8)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_band.add_child(_hint)
	_dots = UiStyle.make_label("", UiStyle.STONE_LIGHT, 8)
	_band.add_child(_dots)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip = UiStyle.button_t("Atla", 64)
	_skip.pressed.connect(skip)
	_root.add_child(_skip)

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(_root)
		_show_text(true)

# --- API ---
## Sahneyi baştan oynatır. `as_replay`: tekrar izleme (bayrak/kilit yazılmaz; çağıran bilir).
func play(d: CutsceneData, as_replay := false) -> bool:
	if d == null or d.panels.is_empty():
		return false
	if _playing:
		_end(false)
	data = d
	replay = as_replay
	_playing = true
	visible = true
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true
	_prev_music = AudioManager.music_state
	if d.music != &"":
		AudioManager.set_music(d.music)
	_layout()
	_index = -1
	EventBus.cutscene_started.emit(d.id)
	_go_to(0, false)
	return true

func is_playing() -> bool:
	return _playing

func panel_index() -> int:
	return _index

## Dokunuşla aynı: metin yazılıyorsa tamamlar, değilse sonraki pano (sonuncudaysa biter).
func advance() -> void:
	if not _playing or _fading:
		return
	if not text_complete():
		_text.visible_ratio = 1.0
		_hint.visible = true
		return
	next_panel()

func next_panel() -> void:
	if not _playing:
		return
	if _index + 1 >= data.panels.size():
		_end(true)
	else:
		_go_to(_index + 1, true)

## "Geç": sahne hemen biter (yine bir kez gösterilmiş sayılır).
func skip() -> void:
	if _playing:
		_end(true)

func text_complete() -> bool:
	return _text.visible_ratio >= 1.0 or _text.get_total_character_count() == 0

func current_text() -> String:
	return _text.text

func current_texture() -> Texture2D:
	return _image.texture

func skip_button() -> Button:
	return _skip

## Görselin ekrandaki konumu (kaydırma testi için).
func image_position() -> Vector2:
	return _image.position

# --- İç işleyiş ---
func _go_to(i: int, fade: bool) -> void:
	if fade and fade_time > 0.0:
		_fading = true
		var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(_fade, "color:a", 1.0, fade_time * 0.5)
		tw.tween_callback(_set_panel.bind(i))
		tw.tween_property(_fade, "color:a", 0.0, fade_time * 0.5)
		tw.tween_callback(func() -> void: _fading = false)
	else:
		_set_panel(i)

func _set_panel(i: int) -> void:
	if not _playing:
		return
	_index = i
	_t = 0.0
	var p := data.panels[i]
	_image.texture = p.texture
	_image.visible = _image.texture != null
	_show_text(false)
	_hold = maxf(p.duration, float(_text.get_total_character_count()) / maxf(read_chars_per_sec, 1.0) + 1.5)
	_dots.text = "%d/%d" % [i + 1, data.panels.size()]
	_update_image()

func _show_text(keep_progress: bool) -> void:
	if data == null or _index < 0:
		return
	var ratio := _text.visible_ratio
	_text.text = tr(data.panels[_index].text)
	_text.visible_ratio = ratio if keep_progress else 0.0
	_hint.visible = text_complete()

func _process(delta: float) -> void:
	if not _playing or _index < 0:
		return
	if not _fading:
		_t += delta
	var n := _text.get_total_character_count()
	if n > 0 and _text.visible_ratio < 1.0:
		_text.visible_ratio = minf(1.0, _text.visible_ratio + delta * chars_per_sec / float(n))
		_hint.visible = _text.visible_ratio >= 1.0
	_update_image()
	if _t >= _hold and not _fading:
		next_panel()

## Ken Burns: görsel kaplanan alandan büyükse kaydırma payı içinde `pan_from` → `pan_to` gider.
func _update_image() -> void:
	var tex := _image.texture
	if tex == null or data == null or _index < 0:
		return
	var p := data.panels[_index]
	var vp := _root.size if _root.size.x > 0.0 else get_viewport().get_visible_rect().size
	var k := clampf(_t / maxf(_hold, 0.01), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var ts := Vector2(tex.get_size())
	# Ekranı kaplayacak en küçük ölçek (ör. 704x396 → 1.0 ile 640x360'ı kaplar).
	var cover := maxf(vp.x / ts.x, vp.y / ts.y)
	var s := maxf(cover, lerpf(p.zoom_from, p.zoom_to, k))
	var size := (ts * s).round()
	var slack := size - vp
	var pan := p.pan_from.lerp(p.pan_to, k)
	_image.size = size
	_image.position = Vector2(-slack.x * (pan.x + 1.0) * 0.5, -slack.y * (pan.y + 1.0) * 0.5).round()

func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var ins := UiStyle.safe_insets(vp)
	_band.position = Vector2(0, vp.y - band_height)
	_band.size = Vector2(vp.x, band_height)
	var left := ins.x + 16.0
	var right := ins.z + 16.0
	_text.position = Vector2(left, 4)
	_text.size = Vector2(vp.x - left - right, band_height - 16.0)
	_hint.position = Vector2(left, band_height - 13.0)
	_hint.size = Vector2(vp.x - left - right, 10)
	_dots.position = Vector2(left, band_height - 13.0)
	_dots.size = Vector2(60, 10)
	_skip.position = Vector2(vp.x - ins.z - 8.0 - maxf(_skip.size.x, 64.0), ins.y + 8.0)

func _on_gui_input(event: InputEvent) -> void:
	# Dokunuşla birlikte gelen fare basışı sayılmaz (yoksa bir dokunuş iki kez işler).
	var tap: bool = event is InputEventScreenTouch and event.pressed
	if tap:
		advance()
		_root.accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if not _playing:
		return
	# Masaüstü testi: etkileşim tuşu ilerletir. Geri tuşu (Android) / Esc sahneyi geçer.
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept"):
		advance()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_cancel"):
		skip()
		get_viewport().set_input_as_handled()

func _end(emit: bool) -> void:
	var id := data.id if data != null else &""
	_playing = false
	_fading = false
	visible = false
	_index = -1
	_image.texture = null  # pano bellekten düşsün
	_fade.color.a = 0.0
	if data != null and data.restore_music and data.music != &"" and _prev_music != &"":
		AudioManager.set_music(_prev_music)
	if _paused_by_me:
		_paused_by_me = false
		if not GameState.is_game_over:
			get_tree().paused = false
	if emit:
		finished.emit(id)
		EventBus.cutscene_finished.emit(id)

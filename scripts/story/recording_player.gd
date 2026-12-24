class_name RecordingPlayer
extends CanvasLayer
## Ses kaydı oynatıcı (B2). Sahne: scenes/story/recording_player.tscn. Oyunu durdurmaz.
## Etkin dilin ses dosyası (`RecordingData.audio_path`) varsa çalar ve altyazıları süreye bölüştürür;
## yoksa "sessiz kip": altyazılar okuma süresince (en az `target_seconds`) gösterilir.
## Açık bir diyalog ya da ara sahne varsa onların bitmesini bekler. Oyun sürerken
## altyazı üst şeritte durur (`Hud.message_spot`) ve dokunuşu almaz: altındaki ödeme dokunuşu yutulmaz. Oyun duraklıyken
## (belge arşivinden dinlerken) ortada durur, dokununca kapanır.

signal finished(recording_id: StringName)

const GROUP := &"recording_player"
## Sessiz kipte okuma hızı (harf/sn).
@export var read_chars_per_sec := 13.0
## Her altyazı en az bu kadar kalır (sn).
@export var min_line_sec := 2.0
@export var panel_width := 380.0

var recording: RecordingData
var _queued: RecordingData
var _playing := false
var _silent := true
var _t := 0.0
var _total := 0.0
var _line_ends: Array[float] = []
var _line := -1

var _audio: AudioStreamPlayer
var _panel: PanelContainer
var _icon: Label
var _speaker: Label
var _text: Label

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	_audio = AudioStreamPlayer.new()
	_audio.bus = &"SFX" if AudioServer.get_bus_index(&"SFX") >= 0 else &"Master"
	add_child(_audio)
	_panel = PanelContainer.new()
	_panel.theme = UiStyle.make_theme()
	_panel.add_theme_stylebox_override("panel", UiStyle.flat_box(Color(UiStyle.INK, 0.85), UiStyle.STONE_DARK, 1, 6))
	_panel.gui_input.connect(_on_gui_input)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_panel.add_child(box)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	box.add_child(head)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon = UiStyle.make_label("", UiStyle.BAD, 9)
	head.add_child(_icon)
	_speaker = UiStyle.make_label("", UiStyle.LAMP, 10)
	head.add_child(_speaker)
	_text = UiStyle.make_label("", UiStyle.PAPER, 10)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(panel_width - 12.0, 0)
	box.add_child(_text)
	visible = false
	EventBus.cutscene_finished.connect(func(_id: StringName) -> void: _try_queued())

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _playing:
		_show_line(_line)

# --- API ---
## Kaydı çalar. Diyalog/ara sahne açıksa onlar bitince başlar. Dönüş: hemen başladıysa true.
func play(rec: RecordingData) -> bool:
	if rec == null or rec.lines.is_empty():
		return false
	if _blocked():
		_queued = rec
		var box := _dialogue_box()
		if box != null and not box.idle.is_connected(_try_queued):
			box.idle.connect(_try_queued, CONNECT_ONE_SHOT)
		return false
	_start(rec)
	return true

func stop() -> void:
	_queued = null
	if _playing:
		_finish()

func is_playing() -> bool:
	return _playing

func is_silent() -> bool:
	return _silent

func queued() -> RecordingData:
	return _queued

func line_index() -> int:
	return _line

func subtitle_text() -> String:
	return _text.text

func speaker_text() -> String:
	return _speaker.text

## Toplam gösterim süresi (sn).
func total_time() -> float:
	return _total

# --- İç işleyiş ---
func _blocked() -> bool:
	var box := _dialogue_box()
	if box != null and box.is_busy():
		return true
	var cs := get_tree().get_first_node_in_group(CutscenePlayer.GROUP) as CutscenePlayer
	return cs != null and cs.is_playing()

func _try_queued() -> void:
	if _queued == null or _blocked():
		return
	var r := _queued
	_queued = null
	_start(r)

func _start(rec: RecordingData) -> void:
	if _playing:
		_audio.stop()
	recording = rec
	_playing = true
	_t = 0.0
	var lang := TranslationServer.get_locale().left(2)
	var stream := rec.audio_stream(lang)
	_silent = stream == null
	# Satır süreleri: metin uzunluğuyla orantılı. Ses varsa toplam = ses süresi.
	var weights: Array[float] = []
	var sum := 0.0
	for l in rec.lines:
		var w := maxf(float(tr(String(l.get("text", ""))).length()), 1.0)
		weights.append(w)
		sum += w
	if _silent:
		_total = maxf(rec.target_seconds, sum / maxf(read_chars_per_sec, 1.0) + min_line_sec)
	else:
		_total = maxf(stream.get_length(), 0.5)
		_audio.stream = stream
		_audio.play()
	_line_ends.clear()
	var acc := 0.0
	for w in weights:
		acc += _total * w / sum
		_line_ends.append(acc)
	_icon.text = "((•))" if rec.kind == &"radio" else "[▶]"
	get_tree().call_group(HintOverlay.GROUP, &"hold")
	var hud := get_tree().get_first_node_in_group(Hud.GROUP) as Hud
	if hud != null and not hud.band_changed.is_connected(_on_band_changed):
		hud.band_changed.connect(_on_band_changed)
	visible = true
	_layout()
	_show_line(0)

## Uzayan görev satırı ya da yeni bildirim altyazının altına girmesin: aynı karede yer değiştirir.
func _on_band_changed() -> void:
	if _playing:
		_layout()

func _show_line(i: int) -> void:
	if recording == null or i < 0 or i >= recording.lines.size():
		return
	_line = i
	var l: Dictionary = recording.lines[i]
	_speaker.text = tr(String(l.get("speaker", recording.speaker)))
	_text.text = tr(String(l.get("text", "")))
	_layout.call_deferred()

func _process(delta: float) -> void:
	if not _playing:
		return
	_layout()  # bildirimler, görev satırı ve duraklama yeri değiştirir
	_t += delta
	var i := _line
	while i < _line_ends.size() - 1 and _t >= _line_ends[i]:
		i += 1
	if i != _line:
		_show_line(i)
	if _t >= _total and (_silent or not _audio.playing):
		_finish()

func _finish() -> void:
	var id := recording.id if recording != null else &""
	_playing = false
	_audio.stop()
	visible = false
	_line = -1
	finished.emit(id)
	_try_queued()

func _layout() -> void:
	var vp := get_viewport().get_visible_rect().size
	var ins := UiStyle.safe_insets(vp)
	var paused := get_tree().paused
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP if paused else Control.MOUSE_FILTER_IGNORE
	var area := MenuLayout.content_rect(vp, ins, MenuLayout.DEFAULT_MARGIN)
	var hud := get_tree().get_first_node_in_group(Hud.GROUP) as Hud
	var on_hud := not paused and hud != null and hud.is_visible_in_tree()
	var w := minf(panel_width, hud.message_band(area).size.x if on_hud else area.size.x)
	_text.custom_minimum_size.x = w - 12.0
	_panel.reset_size()
	_panel.size.x = w
	_panel.position = hud.message_spot(area, _panel.size) if on_hud else Vector2(roundf((vp.x - w) * 0.5), ins.y + 128.0)

## Altyazının ekranda kapladığı yer (çalmıyorsa alansız).
func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size) if _playing else Rect2()

func _on_gui_input(event: InputEvent) -> void:
	# Dokunuşla birlikte gelen fare basışı sayılmaz (yoksa bir dokunuş iki kez işler).
	var tap: bool = event is InputEventScreenTouch and event.pressed
	if tap:
		stop()
		_panel.accept_event()

func _dialogue_box() -> DialogueBox:
	return get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox

# --- Ortak erişim ---
## Kaydın çevrilmiş dökümü ("Konuşan: metin" satırları), belge okuyucusu için.
static func transcript(rec: RecordingData) -> String:
	var out := PackedStringArray()
	for l in rec.lines:
		out.append("%s: %s" % [TranslationServer.translate(String(l.get("speaker", rec.speaker))),
				TranslationServer.translate(String(l.get("text", "")))])
	return "\n".join(out)

## Ağaçtaki oynatıcıyı bulur; yoksa geçerli sahneye (ya da verilen düğüme) ekler.
static func ensure(tree: SceneTree, parent: Node = null) -> RecordingPlayer:
	var p := tree.get_first_node_in_group(GROUP) as RecordingPlayer
	if p != null:
		return p
	p = (load("res://scenes/story/recording_player.tscn") as PackedScene).instantiate() as RecordingPlayer
	var host := parent if parent != null else (tree.current_scene if tree.current_scene != null else tree.root)
	host.add_child(p)
	return p

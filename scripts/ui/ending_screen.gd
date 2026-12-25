class_name EndingScreen
extends Control
## Final ekranı: `EventBus.story_ending_reached(ending_id, title, epilogue)` → ekran kararır, başlık,
## kaydırılabilir sonsöz metni ve `GameState.stats` özeti gösterilir. "Yeni Oyun" (`game_restart_requested`,
## kayıt silinir) ve "Devam Et" (serbest oyun). Açık diyalog varsa bitmesi beklenir.
## Oyunu duraklatır; "Devam Et" yalnızca kendi duraklattığını açar.

signal shown(ending_id: StringName)
signal continued

@export var edge_margin := 12.0
## Ekranın kararma süresi (sn); 0 ise anında.
@export var fade_time := 1.2

var _dim: ColorRect
var _panel: PanelContainer
var _title: Label
var _epilogue: Label
var _scroll: ScrollContainer
var _stats: Label
## B1: "Tamamlanan görevler: N" satırı (GDD 5.4).
var _quests: Label
var _new_button: Button
var _continue_button: Button
var _shown := false
var _ending_id: StringName = &""
var _pending: Array = []
var _paused_by_me := false
var _fade: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	_build()
	EventBus.story_ending_reached.connect(_on_ending)
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.97)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	add_child(_panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	_panel.add_child(root)
	_title = UiStyle.make_label("", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE + 6)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_title)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(_scroll)
	_epilogue = UiStyle.make_label("", UiStyle.PAPER, 11)
	_epilogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_epilogue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_epilogue)
	_quests = UiStyle.make_label("", UiStyle.LAMP)
	_quests.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_quests)
	_stats = UiStyle.make_label("", UiStyle.BONE)
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_stats)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	root.add_child(row)
	_continue_button = UiStyle.button_t("Devam Et", 130)
	_continue_button.pressed.connect(_on_continue_pressed)
	row.add_child(_continue_button)
	_new_button = UiStyle.button_t("Yeni Oyun", 130)
	_new_button.pressed.connect(_on_new_pressed)
	row.add_child(_new_button)

## Y1: dil değişince düğmeler, istatistik ve (StoryDirector varsa) başlık ile sonsöz yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if _shown:
			_stats.text = stats_text()
			_quests.text = quests_text()
			var sd := get_tree().get_first_node_in_group(&"story_director") if is_inside_tree() else null
			if sd != null and sd.has_method("epilogue_text") and _ending_id != &"":
				_title.text = sd.ending_title(_ending_id)
				_epilogue.text = sd.epilogue_text(_ending_id)
			layout.call_deferred()

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	var left := ins.x + edge_margin
	var top := ins.y + edge_margin
	var avail := Vector2(vp.x - left - ins.z - edge_margin, vp.y - top - ins.w - edge_margin)
	var w := minf(avail.x, 460.0)
	_panel.custom_minimum_size = Vector2(w, 0)
	# Kaydırma alanındaki metin genişliği bilinmeli; yoksa otomatik satır kaydırma dar genişlikte çok uzun olur.
	_epilogue.custom_minimum_size.x = w - 16.0
	_stats.custom_minimum_size.x = w - 16.0
	_scroll.custom_minimum_size.y = 40.0
	_panel.size = Vector2(w, avail.y)
	_panel.position = Vector2(left + (avail.x - w) * 0.5, top)

func _on_ending(ending_id: StringName, title: String, epilogue: String) -> void:
	if _shown:
		return
	# B2: final ara sahnesi oynuyorsa önce o bitsin.
	var cs := get_tree().get_first_node_in_group(&"cutscene_player")
	if cs != null and cs.has_method("is_playing") and cs.is_playing():
		_pending = [ending_id, title, epilogue]
		if not EventBus.cutscene_finished.is_connected(_on_cutscene_done):
			EventBus.cutscene_finished.connect(_on_cutscene_done, CONNECT_ONE_SHOT)
		return
	var box := _dialogue_box()
	if box != null and box.is_busy():
		# Önce açık diyaloglar bitsin.
		_pending = [ending_id, title, epilogue]
		if not box.idle.is_connected(_on_dialogues_idle):
			box.idle.connect(_on_dialogues_idle, CONNECT_ONE_SHOT)
		return
	show_ending(ending_id, title, epilogue)

func _on_dialogues_idle() -> void:
	if _pending.size() == 3 and not _shown:
		var p := _pending
		_pending = []
		_on_ending(p[0], p[1], p[2])

func _on_cutscene_done(_id: StringName) -> void:
	_on_dialogues_idle()

func _dialogue_box() -> DialogueBox:
	return get_tree().get_first_node_in_group(DialogueBox.GROUP) as DialogueBox

func is_shown() -> bool:
	return _shown

func show_ending(ending_id: StringName, title: String, epilogue: String) -> void:
	_shown = true
	_ending_id = ending_id
	_title.text = title
	_epilogue.text = epilogue
	_scroll.scroll_vertical = 0
	_stats.text = stats_text()
	_quests.text = quests_text()
	visible = true
	layout.call_deferred()
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true
	# Kararma: opaklık 0'dan yükselir (duraklıyken de çalışsın diye tween duraklamaya duyarsız).
	modulate.a = 1.0 if fade_time <= 0.0 else 0.0
	if _fade != null:
		_fade.kill()
	if fade_time > 0.0:
		_fade = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fade.tween_property(self, "modulate:a", 1.0, fade_time)
	shown.emit(ending_id)

## `GameState.stats` özeti: gün, kurtarılan, öldürülen zombi, süre. B1: tamamlanan görevler ayrı satırda
## (`quests_text`).
static func stats_text() -> String:
	var s := GameState.stats
	return UiStyle.tx("Gün %d · Kurtarılan %d · Öldürülen zombi %d · Süre %s") % [
		DayNightManager.day, int(s.get("rescued", 0)), int(s.get("zombies_killed", 0)),
		UiStyle.format_duration(float(s.get("play_time_sec", 0.0)))]

## B1: görev yöneticisinden okunan tamamlanan görev sayısı.
func quests_text() -> String:
	return tr("Tamamlanan görevler: %d") % GameOverScreen.completed_quest_count(get_tree() if is_inside_tree() else null, GameState.stats)

func quests_label_text() -> String:
	return _quests.text

func _on_continue_pressed() -> void:
	continue_playing()

## Serbest oyun: ekran kapanır, oyun devam eder. Aynı final bir daha gösterilmez (aynı oturumda).
func continue_playing() -> void:
	visible = false
	if _paused_by_me:
		_paused_by_me = false
		if not GameState.is_game_over:
			get_tree().paused = false
	continued.emit()
	# Yeni bir final (ör. ikinci karar) gelirse yeniden gösterilebilsin.
	_shown = false

func _on_new_pressed() -> void:
	_new_button.disabled = true
	# Eski kayıt yeni oyunu ezmesin (KARARLAR #14 ile aynı yaklaşım).
	SaveManager.delete_save()
	EventBus.game_restart_requested.emit()

# --- Testler için ---
func title_text() -> String:
	return _title.text

func epilogue_text() -> String:
	return _epilogue.text

func stats_label_text() -> String:
	return _stats.text

func new_game_button() -> Button:
	return _new_button

func continue_button() -> Button:
	return _continue_button

func epilogue_scroll() -> ScrollContainer:
	return _scroll

func ending_id() -> StringName:
	return _ending_id

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

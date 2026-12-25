class_name GameOverScreen
extends Control
## "Sığınak düştü" ekranı (GDD 5.4, KARARLAR 82). Karargâh yıkılınca `EventBus.game_over(stats)` ile açılır,
## oyunu duraklatır. "Sabah kaydından sürdür" o günün sabahını yükler (ilk gün sabah kaydı yoktur, düğme gizlenir).
## "Yeniden Başla" `EventBus.game_restart_requested` yayar (GameState sahneyi yeniden yükler).
## B1: "Tamamlanan görevler: N" satırı (GDD 5.4); sayı görev yöneticisinden okunur (`completed_quest_count`).

@export var shown_resources: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL]
@export var edge_margin := 12.0

var _dim: ColorRect
var _panel: PanelContainer
var _rows: VBoxContainer
var _restart_button: Button
var _morning_button: Button
var _row_labels: Dictionary = {}
var _last_stats: Dictionary = {}
var _shown := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	_build()
	EventBus.game_over.connect(show_stats)
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.85)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.frame_box(10))
	add_child(_panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	_panel.add_child(root)
	var title := UiStyle.label_t("Sığınak düştü", UiStyle.BAD, UiStyle.TITLE_FONT_SIZE + 4)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 3)
	root.add_child(_rows)
	for key in ["day", "rescued", "resources", "zombies_killed", "quests", "time"]:
		var l := UiStyle.make_label("")
		_rows.add_child(l)
		_row_labels[key] = l
	_morning_button = UiStyle.button_t("Sabah kaydından sürdür", 200)
	_morning_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_morning_button.pressed.connect(_on_morning_pressed)
	root.add_child(_morning_button)
	_restart_button = UiStyle.button_t("Yeniden Başla", 160)
	_restart_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_restart_button.pressed.connect(_on_restart_pressed)
	root.add_child(_restart_button)

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	var avail := Vector2(vp.x - ins.x - ins.z - edge_margin * 2.0, vp.y - ins.y - ins.w - edge_margin * 2.0)
	var w := minf(avail.x, 300.0)
	_panel.custom_minimum_size = Vector2(w, 0)
	_panel.size = Vector2(w, 0)
	# Yüksekliği içeriğe göre ayarlanır ve ortalanır (içerik yerleşince).
	_panel.reset_size()
	var h := minf(_panel.size.y, avail.y)
	_panel.position = Vector2(ins.x + edge_margin + (avail.x - w) * 0.5, ins.y + edge_margin + (avail.y - h) * 0.5)

## Y1: dil değişince başlık, düğme ve gösterilen istatistikler yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if not _last_stats.is_empty():
			_fill_rows(_last_stats)

func is_shown() -> bool:
	return _shown

## `stats`: GameState.game_over özeti (day, rescued, zombies_killed, play_time_sec, resources).
func show_stats(stats: Dictionary) -> void:
	_shown = true
	_fill_rows(stats)
	_restart_button.disabled = false
	_morning_button.disabled = false
	_morning_button.visible = SaveManager.has_save(SaveManager.SLOT_MORNING)
	visible = true
	layout.call_deferred()
	get_tree().paused = true

func _fill_rows(stats: Dictionary) -> void:
	_last_stats = stats
	_row_labels["day"].text = tr("Ulaşılan gün: %d") % int(stats.get("day", 1))
	_row_labels["rescued"].text = tr("Kurtarılan insan: %d") % int(stats.get("rescued", 0))
	_row_labels["resources"].text = tr("Toplam kaynak: %s") % _format_resources(stats.get("resources", {}))
	_row_labels["zombies_killed"].text = tr("Öldürülen zombi: %d") % int(stats.get("zombies_killed", 0))
	_row_labels["quests"].text = tr("Tamamlanan görevler: %d") % completed_quest_count(get_tree() if is_inside_tree() else null, stats)
	_row_labels["time"].text = tr("Hayatta kalma süresi: %s") % UiStyle.format_duration(float(stats.get("play_time_sec", 0.0)))

## B1: tamamlanan görev sayısı. Görev yöneticisinin listesi (kayıtla yüklenir) ile oturum istatistiğinin
## (`stats.quests_completed`) büyüğü; yönetici yoksa istatistik.
static func completed_quest_count(tree: SceneTree, stats: Dictionary) -> int:
	var n := int(stats.get("quests_completed", 0))
	var qm := QuestManager.find(tree) if tree != null else null
	if qm != null:
		n = maxi(n, qm.completed_quests().size())
	return n

func _format_resources(res: Dictionary) -> String:
	var parts: PackedStringArray = []
	for type in shown_resources:
		parts.append("%s %d" % [UiStyle.resource_name(type), int(res.get(type, res.get(String(type), 0)))])
	return ", ".join(parts)

func _on_morning_pressed() -> void:
	# Okunamayan kayıt: yalnız yeniden başlamak kalır.
	if SaveManager.read_save(SaveManager.SLOT_MORNING).is_empty():
		_morning_button.visible = false
		return
	_morning_button.disabled = true
	_restart_button.disabled = true
	SaveManager.load_game(SaveManager.SLOT_MORNING)

func _on_restart_pressed() -> void:
	_restart_button.disabled = true
	_morning_button.disabled = true
	EventBus.game_restart_requested.emit()

func row_text(key: String) -> String:
	return (_row_labels[key] as Label).text

func morning_button() -> Button:
	return _morning_button

func restart_button() -> Button:
	return _restart_button

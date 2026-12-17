class_name Hud
extends Control
## Ana oyun ekranı bilgileri (GDD 15.1): gün, saat, gündüz/gece, kaynaklar, oyuncu canı.
## Sol üst köşede durur; sağ üstte A'nın menü butonu, alt köşelerde kontroller var.
## Aktif görev alanı yok (görev sistemi MVP'de yok).

## Gösterilecek kaynaklar. Yeni kaynak göstermek için listeye eklemek yeter.
@export var shown_resources: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL]
## Güvenli alandan sonra kenar boşluğu (A'nın kontrolleriyle aynı).
@export var edge_margin := 12.0

var _panel: PanelContainer
var _day_label: Label
var _clock_label: Label
var _phase_swatch: ColorRect
var _phase_label: Label
var _res_labels: Dictionary = {}
var _hp_fill: ColorRect
var _hp_label: Label
var _hp_back: ColorRect
const HP_BAR_SIZE := Vector2(96, 8)

var _health := 0.0
var _max_health := 1.0
var _last_clock := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiStyle.make_theme()
	_build()
	EventBus.resource_changed.connect(_on_resource_changed)
	EventBus.player_health_changed.connect(_on_health_changed)
	# Sinyaller sahne kurulurken kaçmış olabilir: ilk değerleri doğrudan oku.
	for type in shown_resources:
		_set_resource(type, ResourceManager.get_amount(type))
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER)
	var hc := HealthComponent.of(player)
	if hc != null:
		_on_health_changed(hc.health, hc.max_health)
	else:
		_on_health_changed(Balance.PLAYER_MAX_HEALTH, Balance.PLAYER_MAX_HEALTH)
	get_viewport().size_changed.connect(layout)
	layout()
	refresh_time()

func _process(_delta: float) -> void:
	refresh_time()

func _build() -> void:
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 3)
	_panel.add_child(col)

	# Gün, saat, gündüz/gece
	var time_row := HBoxContainer.new()
	time_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_theme_constant_override("separation", 6)
	col.add_child(time_row)
	_phase_swatch = ColorRect.new()
	_phase_swatch.custom_minimum_size = Vector2(10, 10)
	_phase_swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_phase_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_child(_phase_swatch)
	_day_label = UiStyle.make_label("Gün 1", UiStyle.PAPER)
	time_row.add_child(_day_label)
	_clock_label = UiStyle.make_label("06:00", UiStyle.BONE)
	time_row.add_child(_clock_label)
	_phase_label = UiStyle.make_label("Gündüz", UiStyle.LAMP)
	time_row.add_child(_phase_label)

	# Kaynaklar
	var res_row := HBoxContainer.new()
	res_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	res_row.add_theme_constant_override("separation", 10)
	col.add_child(res_row)
	for type in shown_resources:
		var box := HBoxContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 3)
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(8, 8)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sw.color = UiStyle.resource_color(type)
		box.add_child(sw)
		var l := UiStyle.make_label("%s 0" % UiStyle.resource_name(type))
		box.add_child(l)
		res_row.add_child(box)
		_res_labels[type] = l

	# Can çubuğu
	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 6)
	col.add_child(hp_row)
	_hp_back = ColorRect.new()
	_hp_back.custom_minimum_size = HP_BAR_SIZE
	_hp_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_back.color = UiStyle.INK
	hp_row.add_child(_hp_back)
	_hp_fill = ColorRect.new()
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill.position = Vector2(1, 1)
	_hp_fill.size = HP_BAR_SIZE - Vector2(2, 2)
	_hp_back.add_child(_hp_fill)
	_hp_label = UiStyle.make_label("")
	hp_row.add_child(_hp_label)

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	_panel.position = Vector2(ins.x + edge_margin, ins.y + edge_margin)

# --- Güncelleme ---
func refresh_time() -> void:
	var night := DayNightManager.is_night()
	_day_label.text = "Gün %d" % DayNightManager.day
	var clock := UiStyle.format_clock(DayNightManager.clock_hours())
	if clock != _last_clock:
		_last_clock = clock
		_clock_label.text = clock
	_phase_label.text = "Gece" if night else "Gündüz"
	_phase_label.add_theme_color_override("font_color", UiStyle.MOON if night else UiStyle.LAMP)
	_phase_swatch.color = UiStyle.MOON if night else UiStyle.LAMP

func _on_resource_changed(type: StringName, amount: int) -> void:
	_set_resource(type, amount)

func _set_resource(type: StringName, amount: int) -> void:
	var l: Label = _res_labels.get(type)
	if l != null:
		l.text = "%s %d" % [UiStyle.resource_name(type), amount]

func _on_health_changed(current: float, maximum: float) -> void:
	_health = current
	_max_health = maxf(maximum, 0.001)
	var ratio := clampf(_health / _max_health, 0.0, 1.0)
	_hp_fill.size.x = (HP_BAR_SIZE.x - 2.0) * ratio
	_hp_fill.color = UiStyle.GOOD if ratio > 0.6 else (UiStyle.WARN if ratio > 0.3 else UiStyle.BAD)
	_hp_label.text = "%d/%d" % [ceili(_health), int(_max_health)]

## Testler için: gösterilen metinler.
func resource_text(type: StringName) -> String:
	var l: Label = _res_labels.get(type)
	return l.text if l != null else ""

func day_text() -> String:
	return _day_label.text

func clock_text() -> String:
	return _clock_label.text

func phase_text() -> String:
	return _phase_label.text

func health_text() -> String:
	return _hp_label.text

func health_ratio() -> float:
	return clampf(_health / _max_health, 0.0, 1.0)

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.get_combined_minimum_size())

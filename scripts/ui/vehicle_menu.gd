class_name VehicleMenu
extends Control
## Araç yolculuk seçimi: araçtaki "Sür" noktasına dokunulunca (`EventBus.vehicle_menu_requested`) hedef
## listesi açılır. Her hedef: bölge adı, yakıt maliyeti, gidilemiyorsa nedeni. Seçilince `Vehicle.travel_to`.
## Açıkken oyun duraklar (yönetim ekranı gibi); kapanınca yalnız kendi duraklattığını açar.

signal opened
signal closed

@export var edge_margin := 12.0

var _vehicle: Vehicle = null
var _dim: ColorRect
var _panel: PanelContainer
var _fuel_label: Label
var _list: VBoxContainer
var _close_button: Button
var _dest_buttons: Dictionary = {}
var _reason_labels: Dictionary = {}
var _open := false
var _paused_by_me := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	_build()
	EventBus.vehicle_menu_requested.connect(_on_requested)
	EventBus.game_over.connect(func(_s: Dictionary) -> void: close())
	EventBus.resource_changed.connect(func(_t: StringName, _a: int) -> void: refresh())
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.7)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiStyle.frame_box(7))
	add_child(_panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	_panel.add_child(root)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	root.add_child(title_row)
	var title := UiStyle.label_t("Araç: hedef seç", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(title)
	_fuel_label = UiStyle.make_label("")
	_fuel_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fuel_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_fuel_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_row.add_child(_fuel_label)
	_close_button = UiStyle.button_t("Kapat", 72)
	_close_button.pressed.connect(close)
	title_row.add_child(_close_button)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	scroll.add_child(_list)

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	var left := ins.x + edge_margin
	var top := ins.y + edge_margin
	var avail := Vector2(vp.x - left - ins.z - edge_margin, vp.y - top - ins.w - edge_margin)
	var w := minf(avail.x, 420.0)
	var h := minf(avail.y, 260.0)
	_panel.custom_minimum_size = Vector2(w, 0)
	_panel.size = Vector2(w, h)
	_panel.position = Vector2(left + (avail.x - w) * 0.5, top + (avail.y - h) * 0.5)

func _on_requested(vehicle: Node) -> void:
	open(vehicle as Vehicle)

func is_open() -> bool:
	return _open

func open(vehicle: Vehicle) -> void:
	if vehicle == null or GameState.is_game_over:
		return
	_vehicle = vehicle
	_open = true
	visible = true
	refresh()
	if not get_tree().paused:
		get_tree().paused = true
		_paused_by_me = true
	opened.emit()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	_vehicle = null
	if _paused_by_me:
		_paused_by_me = false
		if not GameState.is_game_over:
			get_tree().paused = false
	closed.emit()

## Y1: dil değişince sabit metinler ve (açıksa) hedef listesi yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		if _open:
			refresh()

## Gidilemiyorsa nedeni (boşsa gidilebilir): gece, yakıt eksik, araç yerleşimde değil.
static func block_reason(v: Vehicle, region_id: StringName) -> String:
	if not v.at_home():
		return UiStyle.tx("Araç yerleşimde değil")
	if DayNightManager.is_night():
		return UiStyle.tx("Yalnız gündüz")
	var lack := v.fuel_cost(region_id) - ResourceManager.get_amount(Const.RES_FUEL)
	if lack > 0:
		return UiStyle.tx("%d yakıt eksik") % lack
	return ""

func refresh() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_dest_buttons.clear()
	_reason_labels.clear()
	if _vehicle == null:
		return
	_fuel_label.text = tr("Yakıt: %d") % ResourceManager.get_amount(Const.RES_FUEL)
	var dests := _vehicle.destinations()
	if dests.is_empty():
		_list.add_child(UiStyle.label_t("Gidilecek açık bölge yok", UiStyle.STONE_LIGHT))
		return
	for id in dests:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_list.add_child(row)
		var b := UiStyle.make_button(tr("%s — %d yakıt") % [Vehicle._region_name(id), _vehicle.fuel_cost(id)])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var reason := block_reason(_vehicle, id)
		b.disabled = not _vehicle.can_travel(id)
		b.pressed.connect(select_destination.bind(id))
		row.add_child(b)
		var l := UiStyle.make_label(reason, UiStyle.BAD)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.custom_minimum_size = Vector2(96, 0)
		row.add_child(l)
		_dest_buttons[id] = b
		_reason_labels[id] = l

## Hedefi seçer: yolculuk olduysa ekran kapanır, olmadıysa liste yenilenir.
func select_destination(id: StringName) -> void:
	if _vehicle == null:
		return
	var v := _vehicle
	if v.travel_to(id):
		close()
	else:
		refresh()

# --- Testler için ---
func destination_ids() -> Array:
	return _dest_buttons.keys()

func destination_button(id: StringName) -> Button:
	return _dest_buttons[id]

func reason_text(id: StringName) -> String:
	return (_reason_labels[id] as Label).text

func fuel_text() -> String:
	return _fuel_label.text

func close_button() -> Button:
	return _close_button

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

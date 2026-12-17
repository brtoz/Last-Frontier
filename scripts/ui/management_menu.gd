class_name ManagementMenu
extends Control
## Yönetim ekranı (GDD 15.2, MVP kadarı): nüfus ve roller, işçi↔asker dönüştürme,
## kaynak durumu, bina listesi. Açıkken oyun duraklar (process_mode = ALWAYS).
## `open_menu` eylemi BIRAKILDIĞINDA açılıp kapanır: A'nın menü butonu, bırakma olayını
## kendi durumunu temizledikten sonra yollar; basma anında duraklatmak butonu takılı bırakırdı.

signal opened
signal closed

const SWAPS := [
	[Const.ROLE_WORKER, Const.ROLE_SOLDIER, "İşçiyi Asker Yap"],
	[Const.ROLE_SOLDIER, Const.ROLE_WORKER, "Askeri İşçi Yap"],
]
const MAX_PANEL_WIDTH := 560.0

@export var shown_resources: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL]
@export var edge_margin := 12.0

var _dim: ColorRect
var _panel: PanelContainer
var _pop_box: VBoxContainer
var _pop_count_label: Label
var _role_labels: VBoxContainer
var _swap_buttons: Array[Button] = []
var _res_labels: Dictionary = {}
var _site_list: VBoxContainer
var _close_button: Button
var _save_button: Button
var _load_button: Button
var _save_label: Label
var _open := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiStyle.make_theme()
	_build()
	EventBus.population_changed.connect(func(_c: Dictionary) -> void: _refresh_population())
	EventBus.unit_role_changed.connect(func(_u: Node, _r: StringName) -> void: _refresh_population())
	EventBus.resource_changed.connect(func(_t: StringName, _a: int) -> void: _refresh_resources())
	EventBus.game_over.connect(func(_s: Dictionary) -> void: close())
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.7)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	add_child(_panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	_panel.add_child(root)

	var title_row := HBoxContainer.new()
	root.add_child(title_row)
	var title := UiStyle.make_label("Yönetim", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(title)
	_close_button = UiStyle.make_button("Kapat", 80)
	_close_button.pressed.connect(close)
	title_row.add_child(_close_button)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)

	# Sol sütun: nüfus ve kaynaklar
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)

	_pop_box = VBoxContainer.new()
	_pop_box.add_theme_constant_override("separation", 3)
	left.add_child(_pop_box)
	_pop_box.add_child(UiStyle.make_label("Nüfus", UiStyle.WARN))
	_pop_count_label = UiStyle.make_label("")
	_pop_box.add_child(_pop_count_label)
	_role_labels = VBoxContainer.new()
	_pop_box.add_child(_role_labels)
	for swap in SWAPS:
		var b := UiStyle.make_button(swap[2])
		b.pressed.connect(_on_swap_pressed.bind(swap[0], swap[1]))
		_pop_box.add_child(b)
		_swap_buttons.append(b)

	left.add_child(UiStyle.make_label("Kaynaklar", UiStyle.WARN))
	for type in shown_resources:
		var l := UiStyle.make_label("")
		l.add_theme_color_override("font_color", UiStyle.resource_color(type))
		left.add_child(l)
		_res_labels[type] = l

	# Kayıt satırı (F): Kaydet / Yükle ve kısa sonuç yazısı
	var save_row := HBoxContainer.new()
	save_row.add_theme_constant_override("separation", 6)
	left.add_child(save_row)
	_save_button = UiStyle.make_button("Kaydet", 80)
	_save_button.pressed.connect(_on_save_pressed)
	save_row.add_child(_save_button)
	_load_button = UiStyle.make_button("Yükle", 80)
	_load_button.pressed.connect(_on_load_pressed)
	save_row.add_child(_load_button)
	_save_label = UiStyle.make_label("", UiStyle.WARN)
	_save_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	save_row.add_child(_save_label)

	# Sağ sütun: bina listesi
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 3)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	right.add_child(UiStyle.make_label("Binalar", UiStyle.WARN))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_site_list = VBoxContainer.new()
	_site_list.add_theme_constant_override("separation", 2)
	_site_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_site_list)

func layout() -> void:
	var vp := get_viewport_rect().size
	var ins := UiStyle.safe_insets(vp)
	var left := ins.x + edge_margin
	var top := ins.y + edge_margin
	var avail := Vector2(vp.x - left - ins.z - edge_margin, vp.y - top - ins.w - edge_margin)
	var w := minf(avail.x, MAX_PANEL_WIDTH)
	_panel.custom_minimum_size = Vector2(w, 0)
	_panel.size = Vector2(w, avail.y)
	_panel.position = Vector2(left + (avail.x - w) * 0.5, top)

# --- Aç/kapa ---
func is_open() -> bool:
	return _open

func toggle() -> void:
	if _open:
		close()
	else:
		open()

func open() -> void:
	if _open or GameState.is_game_over:
		return
	_open = true
	visible = true
	_save_label.text = ""
	refresh()
	get_tree().paused = true
	opened.emit()

func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	if not GameState.is_game_over:
		get_tree().paused = false
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released(&"open_menu"):
		toggle()
		get_viewport().set_input_as_handled()

# --- İçerik ---
func refresh() -> void:
	_refresh_population()
	_refresh_resources()
	_refresh_sites()

func unit_manager() -> Node:
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um != null and um.has_method("get_counts") and um.has_method("can_change_role") and um.has_method("change_role"):
		return um
	return null

func _refresh_population() -> void:
	var um := unit_manager()
	# Birlik yönetimi yoksa (D henüz yok) bölüm hata vermeden gizlenir.
	_pop_box.visible = um != null
	if um == null:
		return
	var counts: Dictionary = um.get_counts()
	var total := 0
	for role in counts:
		total += int(counts[role])
	_pop_count_label.text = "Toplam: %d" % total
	for c in _role_labels.get_children():
		c.queue_free()
		_role_labels.remove_child(c)
	var roles: Array = [Const.ROLE_WORKER, Const.ROLE_SOLDIER]
	for role in counts:
		if not roles.has(role) and int(counts[role]) > 0:
			roles.append(role)
	for role in roles:
		_role_labels.add_child(UiStyle.make_label("%s: %d" % [UiStyle.role_name(role), int(counts.get(role, 0))]))
	for i in SWAPS.size():
		_swap_buttons[i].disabled = not um.can_change_role(SWAPS[i][0], SWAPS[i][1])

func _on_swap_pressed(from_role: StringName, to_role: StringName) -> void:
	var um := unit_manager()
	if um == null or not um.can_change_role(from_role, to_role):
		_refresh_population()
		return
	um.change_role(from_role, to_role)
	_refresh_population()

func _refresh_resources() -> void:
	for type in _res_labels:
		(_res_labels[type] as Label).text = "%s: %d" % [UiStyle.resource_name(type), ResourceManager.get_amount(type)]

func _refresh_sites() -> void:
	for c in _site_list.get_children():
		_site_list.remove_child(c)
		c.queue_free()
	var sites := get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES)
	sites.sort_custom(func(a: Node, b: Node) -> bool: return a.global_position.x < b.global_position.x)
	for site in sites:
		var row := site_row_text(site)
		_site_list.add_child(UiStyle.make_label(row[0], row[1]))
	if sites.is_empty():
		_site_list.add_child(UiStyle.make_label("İnşa noktası yok", UiStyle.STONE_LIGHT))

## Bir inşa noktasının satırı: [metin, renk]. Duck-typing: `state` (0 boş, 1 inşa, 2 tamam), `building_data`, `job`.
static func site_row_text(site: Node) -> Array:
	var data = site.get("building_data")
	var name_text: String = data.display_name if data != null else "İnşa noktası"
	var side := "sol" if site.global_position.x < 0.0 else "sağ"
	var state: int = site.get("state")
	match state:
		1:
			var job = site.get("job")
			var pct := int(job.ratio() * 100.0) if job != null else 0
			return ["%s (%s): inşa ediliyor %%%d" % [name_text, side, pct], UiStyle.WARN]
		2:
			return ["%s (%s): tamam" % [name_text, side], UiStyle.GOOD]
	return ["%s (%s): boş" % [name_text, side], UiStyle.STONE_LIGHT]

# --- Kayıt ---
func _on_save_pressed() -> void:
	_save_label.text = "Kaydedildi" if SaveManager.save_game() else "Kaydedilemedi"

func _on_load_pressed() -> void:
	if not SaveManager.has_save():
		_save_label.text = "Kayıt bulunamadı"
		return
	# Başarılıysa sahne yeniden yüklenir ve bu menü silinir; yalnızca hata yazısı gösterilebilir.
	if SaveManager.read_save().is_empty():
		_save_label.text = "Kayıt okunamadı"
		return
	close()
	SaveManager.load_game()

func save_label_text() -> String:
	return _save_label.text

func save_button() -> Button:
	return _save_button

func load_button() -> Button:
	return _load_button

# --- Testler için ---
func swap_button(index: int) -> Button:
	return _swap_buttons[index]

func close_button() -> Button:
	return _close_button

func pop_section_visible() -> bool:
	return _pop_box.visible

func site_row_count() -> int:
	return _site_list.get_child_count()

func site_row_label(index: int) -> String:
	return (_site_list.get_child(index) as Label).text

func resource_line(type: StringName) -> String:
	var l: Label = _res_labels.get(type)
	return l.text if l != null else ""

func role_line_count() -> int:
	return _role_labels.get_child_count()

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

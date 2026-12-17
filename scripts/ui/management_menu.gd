class_name ManagementMenu
extends Control
## Yönetim ekranı (GDD 15.2). Dört sekme: Birlikler (4 rol, dönüşüm düğmeleri, yaralı/aç sayısı),
## Kaynaklar (miktar / kapasite), Binalar (durum, üretim, inşaat ön şartı), Bölgeler (açık/kilitli, ipucu).
## Açıkken oyun duraklar (process_mode = ALWAYS).
## `open_menu` eylemi BIRAKILDIĞINDA açılıp kapanır: A'nın menü butonu, bırakma olayını
## kendi durumunu temizledikten sonra yollar; basma anında duraklatmak butonu takılı bırakırdı.

signal opened
signal closed

const TAB_UNITS := &"units"
const TAB_RESOURCES := &"resources"
const TAB_BUILDINGS := &"buildings"
const TAB_REGIONS := &"regions"
const TABS := [
	[TAB_UNITS, "Birlikler"],
	[TAB_RESOURCES, "Kaynaklar"],
	[TAB_BUILDINGS, "Binalar"],
	[TAB_REGIONS, "Bölgeler"],
]
const MAX_PANEL_WIDTH := 560.0
## Mühimmat bu değerin altındayken kaynak satırı uyarı renginde görünür (HUD ile aynı).
const AMMO_LOW := 10

@export var shown_resources: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD,
		Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL]
@export var edge_margin := 12.0

var _dim: ColorRect
var _panel: PanelContainer
var _pop_box: VBoxContainer
var _pop_count_label: Label
var _role_labels: VBoxContainer
var _swap_buttons: Array[Button] = []
## Dönüşüm düğmelerinin [from, to] çiftleri (UnitManager.ROLE_CHANGES'ten).
var _swaps: Array = []
var _status_label: Label
var _tab_group := ButtonGroup.new()
var _tab_buttons: Dictionary = {}
var _pages: Dictionary = {}
var _tab := TAB_UNITS
var _region_list: VBoxContainer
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
	EventBus.resource_capacity_changed.connect(func(_t: StringName, _c: int) -> void: _refresh_resources())
	EventBus.unit_injured.connect(func(_u: Node) -> void: _refresh_population())
	EventBus.unit_healed.connect(func(_u: Node) -> void: _refresh_population())
	EventBus.food_distributed.connect(func(_f: int, _h: int) -> void: _refresh_population())
	EventBus.region_unlocked.connect(func(_r: Node) -> void: _refresh_regions())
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
	# Arkadaki HUD görünmesin: panel tam opak.
	_panel.add_theme_stylebox_override("panel", UiStyle.flat_box(UiStyle.DUSK_SHADOW, UiStyle.INK, 1, 6))
	add_child(_panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	_panel.add_child(root)

	# Başlık satırı: ad, kayıt sonucu, Kaydet / Yükle / Kapat
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 6)
	root.add_child(title_row)
	var title := UiStyle.make_label("Yönetim", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(title)
	_save_label = UiStyle.make_label("", UiStyle.WARN)
	_save_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(_save_label)
	_save_button = UiStyle.make_button("Kaydet", 72)
	_save_button.pressed.connect(_on_save_pressed)
	title_row.add_child(_save_button)
	_load_button = UiStyle.make_button("Yükle", 72)
	_load_button.pressed.connect(_on_load_pressed)
	title_row.add_child(_load_button)
	_close_button = UiStyle.make_button("Kapat", 72)
	_close_button.pressed.connect(close)
	title_row.add_child(_close_button)

	# Sekme düğmeleri (en az 32 px yüksekliğinde)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	root.add_child(tab_row)
	for t in TABS:
		var b := UiStyle.make_button(t[1])
		b.toggle_mode = true
		b.button_group = _tab_group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_tab.bind(t[0]))
		tab_row.add_child(b)
		_tab_buttons[t[0]] = b

	# Sayfalar: her biri kaydırılabilir; yalnızca seçili olan görünür
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	for t in TABS:
		var scroll := ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.visible = false
		content.add_child(scroll)
		var page := VBoxContainer.new()
		page.add_theme_constant_override("separation", 3)
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(page)
		_pages[t[0]] = page

	_build_units_page(_pages[TAB_UNITS])
	var res_page: VBoxContainer = _pages[TAB_RESOURCES]
	for type in shown_resources:
		var l := UiStyle.make_label("")
		res_page.add_child(l)
		_res_labels[type] = l
	_site_list = _pages[TAB_BUILDINGS]
	_region_list = _pages[TAB_REGIONS]
	select_tab(TAB_UNITS)

func _build_units_page(page: VBoxContainer) -> void:
	_pop_box = VBoxContainer.new()
	_pop_box.add_theme_constant_override("separation", 3)
	page.add_child(_pop_box)
	_pop_count_label = UiStyle.make_label("")
	_pop_box.add_child(_pop_count_label)
	_role_labels = VBoxContainer.new()
	_pop_box.add_child(_role_labels)
	_status_label = UiStyle.make_label("")
	_pop_box.add_child(_status_label)
	# Dönüşüm düğmeleri UnitManager.ROLE_CHANGES'e göre (şu an yalnız işçi↔asker).
	var swap_row := HBoxContainer.new()
	swap_row.add_theme_constant_override("separation", 6)
	_pop_box.add_child(swap_row)
	for from_role in UnitManager.ROLE_CHANGES:
		for to_role in UnitManager.ROLE_CHANGES[from_role]:
			var b := UiStyle.make_button("%s → %s" % [UiStyle.role_name(from_role), UiStyle.role_name(to_role)], 120)
			b.pressed.connect(_on_swap_pressed.bind(from_role, to_role))
			swap_row.add_child(b)
			_swap_buttons.append(b)
			_swaps.append([from_role, to_role])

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

# --- Sekmeler ---
func select_tab(id: StringName) -> void:
	_tab = id
	for key in _pages:
		(_pages[key] as Control).get_parent().visible = key == id
	# set_pressed_no_signal ButtonGroup'taki diğerlerini bırakmaz: hepsini elle ayarla.
	for key in _tab_buttons:
		(_tab_buttons[key] as Button).set_pressed_no_signal(key == id)

func current_tab() -> StringName:
	return _tab

func tab_button(id: StringName) -> Button:
	return _tab_buttons[id]

# --- İçerik ---
func refresh() -> void:
	_refresh_population()
	_refresh_resources()
	_refresh_sites()
	_refresh_regions()
	# Bulunamayan sistemin sekmesi gizlenir; seçili sekme gizlendiyse ilk görünür sekmeye geçilir.
	(_tab_buttons[TAB_UNITS] as Button).visible = _pop_box.visible
	(_tab_buttons[TAB_REGIONS] as Button).visible = not RegionManager.regions().is_empty()
	if not (_tab_buttons[_tab] as Button).visible:
		for t in TABS:
			if (_tab_buttons[t[0]] as Button).visible:
				select_tab(t[0])
				break

func unit_manager() -> Node:
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um != null and um.has_method("get_counts") and um.has_method("can_change_role") and um.has_method("change_role"):
		return um
	return null

func _refresh_population() -> void:
	var um := unit_manager()
	# Birlik yönetimi yoksa bölüm hata vermeden gizlenir.
	_pop_box.visible = um != null
	if um == null:
		return
	var counts: Dictionary = um.get_counts()
	var total := 0
	for role in counts:
		total += int(counts[role])
	_pop_count_label.text = "Toplam: %d" % total
	for c in _role_labels.get_children():
		_role_labels.remove_child(c)
		c.queue_free()
	# Dört rol her zaman listelenir (sayısı 0 olsa da); bilinmeyen rol sayısı > 0 ise eklenir.
	var roles: Array = UnitManager.ROLES.duplicate()
	for role in counts:
		if not roles.has(role) and int(counts[role]) > 0:
			roles.append(role)
	for role in roles:
		_role_labels.add_child(UiStyle.make_label("%s: %d" % [UiStyle.role_name(role), int(counts.get(role, 0))]))
	# Yaralı ve aç sayıları (get_units() yoksa satır gizlenir).
	_status_label.visible = um.has_method("get_units")
	if _status_label.visible:
		var injured := 0
		var hungry := 0
		for u in um.get_units():
			if u.get("injured") == true:
				injured += 1
			if u.get("hungry") == true:
				hungry += 1
		_status_label.text = "Yaralı: %d    Aç: %d" % [injured, hungry]
		_status_label.add_theme_color_override("font_color", UiStyle.BAD if (injured > 0 or hungry > 0) else UiStyle.PAPER)
	for i in _swaps.size():
		_swap_buttons[i].disabled = not um.can_change_role(_swaps[i][0], _swaps[i][1])

func _on_swap_pressed(from_role: StringName, to_role: StringName) -> void:
	var um := unit_manager()
	if um == null or not um.can_change_role(from_role, to_role):
		_refresh_population()
		return
	um.change_role(from_role, to_role)
	_refresh_population()

func _refresh_resources() -> void:
	for type in _res_labels:
		var l: Label = _res_labels[type]
		var amount := ResourceManager.get_amount(type)
		var cap := ResourceManager.get_capacity(type)
		l.text = "%s: %d / %s" % [UiStyle.resource_name(type), amount, str(cap) if cap >= 0 else "sınırsız"]
		var color: Color = UiStyle.resource_color(type)
		if cap >= 0 and amount >= cap:
			color = UiStyle.LAMP
		if type == Const.RES_AMMO and amount < AMMO_LOW:
			color = UiStyle.BAD
		l.add_theme_color_override("font_color", color)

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

func _refresh_regions() -> void:
	for c in _region_list.get_children():
		_region_list.remove_child(c)
		c.queue_free()
	for r in RegionManager.regions():
		var row := region_row_text(r)
		_region_list.add_child(UiStyle.make_label(row[0], row[1]))

## Bir inşa noktasının satırı: [metin, renk]. Duck-typing: `state` (0 boş, 1 inşa, 2 tamam), `building_data`, `job`, `building`.
## Boş noktada ön şart karşılanmıyorsa neden yazılır ("Mühendislik Atölyesi gerekli", "Mühendis gerekli").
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
			var b = site.get("building")
			if b is ProductionBuilding and is_instance_valid(b):
				var st := production_status_text(b)
				return ["%s (%s): tamam, %s" % [name_text, side, st[0]], st[1]]
			return ["%s (%s): tamam" % [name_text, side], UiStyle.GOOD]
	var reason := build_block_reason(site)
	if reason != "":
		return ["%s (%s): %s" % [name_text, side, reason], UiStyle.BAD]
	return ["%s (%s): boş" % [name_text, side], UiStyle.STONE_LIGHT]

## Boş inşa noktası neden kurulamıyor? Ön şart bina yoksa "<Bina> gerekli", inşaatçı rolde birlik yoksa
## "<Rol> gerekli"; engel yoksa "".
static func build_block_reason(site: Node) -> String:
	var data = site.get("building_data")
	if data == null or not site.is_inside_tree():
		return ""
	var tree := site.get_tree()
	if data.has_method("prerequisite_met") and not data.prerequisite_met(tree):
		return "%s gerekli" % data.prerequisite.display_name
	var role: StringName = data.builder_role
	if role != &"":
		var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
		if um != null and um.has_method("get_counts") and int(um.get_counts().get(role, 0)) == 0:
			return "%s gerekli" % UiStyle.role_name(role)
	return ""

## Üretim binasının durum metni: [metin, renk], ör. "çalışıyor, işçi 2/2, parti %40".
static func production_status_text(b: ProductionBuilding) -> Array:
	var label := ""
	var color: Color = UiStyle.GOOD
	match b.get_status():
		ProductionBuilding.Status.WORKING:
			label = "çalışıyor"
		ProductionBuilding.Status.IDLE:
			label = "işçi bekliyor"
			color = UiStyle.STONE_LIGHT
		ProductionBuilding.Status.FULL:
			label = "depo dolu"
			color = UiStyle.LAMP
		ProductionBuilding.Status.NO_INPUT:
			label = "girdi yok"
			color = UiStyle.BAD
	return ["%s, işçi %d/%d, parti %%%d" % [label, b.active_workers(), b.jobs.size(), int(b.batch_ratio() * 100.0)], color]

## Bölge satırı: [metin, renk]. Kilitliyse açılma ipucu eklenir.
static func region_row_text(r: Region) -> Array:
	var data := RegionData.for_id(r.id)
	var name_text := r.display_name if r.display_name != "" else String(r.id)
	if r.is_unlocked:
		var here := RegionManager.current_region == r
		return ["%s: açık%s" % [name_text, " (buradasın)" if here else ""], UiStyle.GOOD if here else UiStyle.PAPER]
	var hint := data.unlock_hint if data != null else ""
	return ["%s: kilitli%s" % [name_text, " — " + hint if hint != "" else ""], UiStyle.STONE_LIGHT]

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
func swap_button_count() -> int:
	return _swap_buttons.size()

func page_visible(id: StringName) -> bool:
	return (_pages[id] as Control).get_parent().visible

func swap_button(index: int) -> Button:
	return _swap_buttons[index]

func close_button() -> Button:
	return _close_button

func pop_section_visible() -> bool:
	return _pop_box.visible

func site_row_count() -> int:
	return _site_list.get_child_count()

func region_row_label(index: int) -> String:
	return (_region_list.get_child(index) as Label).text

func region_row_count() -> int:
	return _region_list.get_child_count()

func status_text() -> String:
	return _status_label.text if _status_label.visible else ""

func site_row_label(index: int) -> String:
	return (_site_list.get_child(index) as Label).text

func resource_line(type: StringName) -> String:
	var l: Label = _res_labels.get(type)
	return l.text if l != null else ""

func role_line_count() -> int:
	return _role_labels.get_child_count()

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

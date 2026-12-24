class_name ManagementMenu
extends Control
## Yönetim ekranı (GDD 15.2-15.4). Altı sekme: Birlikler (4 rol, dönüşüm düğmeleri, yaralı/aç sayısı),
## Kaynaklar (miktar / kapasite), Binalar (durum, üretim, inşaat ön şartı, geliştirme düğmeleri),
## Bölgeler (açık/kilitli, ipucu), Görevler (görev + belge okuyucu), Araştırma (teknoloji ağacı).
## B1 (Aşama 9): Birlikler sekmesinde yerleşim bölümü (moral ayrıntısı ve son olaylar, nüfus/sınır ve Karargâh
## seviyesi, enfekte birlikler ve kalan gün), Binalar'da atölye bekleyen ürünü ve
## Jeneratör durumu, yedinci sekme Ekipman (bulunanlar simge/ad/açıklama, bulunmayanlar "?").
## Açıkken oyun duraklar (process_mode = ALWAYS).
## `open_menu` eylemi BIRAKILDIĞINDA açılıp kapanır: A'nın menü butonu, bırakma olayını
## kendi durumunu temizledikten sonra yollar; basma anında duraklatmak butonu takılı bırakırdı.

signal opened
signal closed

const TAB_UNITS := &"units"
const TAB_RESOURCES := &"resources"
const TAB_BUILDINGS := &"buildings"
const TAB_REGIONS := &"regions"
const TAB_QUESTS := &"quests"
const TAB_RESEARCH := &"research"
const TAB_EQUIPMENT := &"equipment"
const TABS := [
	[TAB_UNITS, "Birlikler"],  # i18n
	[TAB_RESOURCES, "Kaynaklar"],  # i18n
	[TAB_BUILDINGS, "Binalar"],  # i18n
	[TAB_REGIONS, "Bölgeler"],  # i18n
	[TAB_QUESTS, "Görevler"],  # i18n
	[TAB_RESEARCH, "Araştırma"],  # i18n
	[TAB_EQUIPMENT, "Ekipman"],  # i18n
]
## B1: Settlement.recent'te gösterilecek en çok olay sayısı (en yeni üstte).
const RECENT_SHOWN := 5
## B1: A1'in moral olay nedenleri (`MoraleEventsConfig.reason_*`, Türkçe kaynak metin). Burada yalnızca
## çeviri anahtarı olarak çıkarılsınlar diye listelenir; ekrana `tr(reason)` ile basılır.
const MORALE_REASONS := ["Bir hayatta kalan öldü", "Bir hayatta kalan kampa kaçtı", "Yiyecek yetmedi", "Kayıpsız bir gece",  # i18n
	"Bir hayatta kalan kurtarıldı", "Bir görev tamamlandı", "Yağmurlu gün"]  # i18n
## Sekme düğmelerinin iç boşluğu (yedi sekme 480 px genişliğe sığsın).
const TAB_PAD := 3
## Kendi kaydırma alanını yöneten sekmeler (sayfa nesnesi doğrudan eklenir).
const SELF_SCROLLING := [TAB_QUESTS, TAB_RESEARCH]
const MAX_PANEL_WIDTH := 560.0
## Mühimmat bu değerin altındayken kaynak satırı uyarı renginde görünür (HUD ile aynı).
const AMMO_LOW := HudUnlocks.AMMO_LOW

@export var shown_resources: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD,
		Const.RES_AMMO, Const.RES_MEDICINE, Const.RES_FUEL]
@export var edge_margin := 12.0

var _dim: ColorRect
var _panel: PanelContainer
var _pop_box: VBoxContainer
var _pop_count_label: Label
var _role_labels: Container
## Rol değiştirme düğmeleri menüde görünsün mü. Oyun haritasında kapalıdır: roller binalardaki
## tezgâhlardan verilir (RoleStand; Karargâh'ta ilk silah, Kışla'da sonrakiler, Mühendislik Atölyesi'nde alet).
@export var allow_role_swaps := true
var _stand_hint: Label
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
var _upgrade_buttons: Array[Button] = []
var _upgrade_list: VBoxContainer
var _quest_page: QuestPage
var _research_page: ResearchPage
var _close_button: Button
var _pause_button: Button
var _save_button: Button
var _load_button: Button
var _save_label: Label
var _open := false
# B1: yerleşim bölümü ve ekipman
var _barracks_label: Label
var _time_label: Label
var _weather_icon: TextureRect
var _weather_label: Label
var _horde_icon: TextureRect
var _horde_label: Label
var _morale_icon: TextureRect
var _morale_label: Label
var _morale_effect_label: Label
var _recent_box: VBoxContainer
var _pop_line: Label
var _infected_box: VBoxContainer
var _equip_header: Label
var _equip_list: VBoxContainer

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
	EventBus.quest_started.connect(func(_q: StringName) -> void: _refresh_quests())
	EventBus.quest_progressed.connect(func(_q: StringName, _p: int, _g: int) -> void: _refresh_quests())
	EventBus.quest_completed.connect(func(_q: StringName) -> void: _refresh_quests())
	EventBus.quest_failed.connect(func(_q: StringName) -> void: _refresh_quests())
	EventBus.document_found.connect(func(_d: StringName) -> void: _refresh_quests())
	EventBus.research_started.connect(func(_r: StringName) -> void: _refresh_research())
	EventBus.research_completed.connect(func(_r: StringName) -> void: _refresh_research())
	EventBus.building_upgraded.connect(func(_b: Node, _l: int) -> void: _refresh_sites())
	EventBus.game_over.connect(func(_s: Dictionary) -> void: close())
	# B1
	EventBus.morale_changed.connect(func(_v: float, _t: StringName) -> void: _refresh_settlement())
	EventBus.population_cap_changed.connect(func(_c: int) -> void: _refresh_settlement())
	EventBus.unit_infected.connect(func(_u: Node) -> void: _refresh_settlement())
	EventBus.unit_cured.connect(func(_u: Node) -> void: _refresh_settlement())
	EventBus.unit_died.connect(func(_u: Node) -> void: _refresh_settlement.call_deferred())
	EventBus.unit_fled.connect(func(_u: Node) -> void: _refresh_settlement.call_deferred())
	EventBus.equipment_found.connect(func(_e: StringName) -> void: _refresh_equipment())
	get_viewport().size_changed.connect(layout)
	visible = false
	layout()

func _build() -> void:
	_dim = ColorRect.new()
	_dim.color = Color(UiStyle.INK, 0.9)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	# Arkadaki HUD görünmesin: panel tam opak.
	_panel.add_theme_stylebox_override("panel", UiStyle.frame_box(7))
	add_child(_panel)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	_panel.add_child(root)

	# Sekme düğmeleri (en az 32 px yüksekliğinde)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 4)
	root.add_child(tab_row)
	for t in TABS:
		var b := UiStyle.button_t(t[1])
		_compact_tab(b)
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
		if SELF_SCROLLING.has(t[0]):
			var holder := VBoxContainer.new()
			holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
			holder.visible = false
			content.add_child(holder)
			var own: VBoxContainer = QuestPage.new() if t[0] == TAB_QUESTS else ResearchPage.new()
			holder.add_child(own)
			_pages[t[0]] = own
			continue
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
	_quest_page = _pages[TAB_QUESTS]
	_research_page = _pages[TAB_RESEARCH]

	_build_units_page(_pages[TAB_UNITS])
	var res_page: VBoxContainer = _pages[TAB_RESOURCES]
	for type in shown_resources:
		var rrow := HBoxContainer.new()
		rrow.add_theme_constant_override("separation", 4)
		rrow.add_child(UiIcons.make_icon(UiIcons.resource_icon(type)))
		var l := UiStyle.make_label("")
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rrow.add_child(l)
		res_page.add_child(rrow)
		_res_labels[type] = l
	_site_list = VBoxContainer.new()
	_site_list.add_theme_constant_override("separation", 3)
	_pages[TAB_BUILDINGS].add_child(_site_list)
	_upgrade_list = VBoxContainer.new()
	_upgrade_list.add_theme_constant_override("separation", 3)
	_pages[TAB_BUILDINGS].add_child(_upgrade_list)
	_region_list = _pages[TAB_REGIONS]
	_build_equipment_page(_pages[TAB_EQUIPMENT])

	# Alt satır: kayıt sonucu, Kaydet / Yükle / Duraklat (silik) ve Kapat. Üstte yalnız sekmeler kalır.
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 4)
	root.add_child(foot)
	_save_label = UiStyle.label_t("", UiStyle.WARN)
	_save_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_save_label)
	_save_button = UiStyle.button_t("Kaydet", 64)
	_save_button.pressed.connect(_on_save_pressed)
	_load_button = UiStyle.button_t("Yükle", 64)
	_load_button.pressed.connect(_on_load_pressed)
	_pause_button = UiStyle.button_t("Duraklat", 64)
	_pause_button.pressed.connect(_on_pause_pressed)
	for fb: Button in [_save_button, _load_button, _pause_button]:
		_quiet_button(fb)
		foot.add_child(fb)
	_close_button = UiStyle.button_t("Kapat", 72)
	_close_button.pressed.connect(close)
	foot.add_child(_close_button)
	select_tab(TAB_UNITS)

## İkincil düğme: çerçevesiz, silik yazı (basılıyken sarı). Asıl içerikten göz çalmaz.
static func _quiet_button(b: Button) -> void:
	b.add_theme_stylebox_override("normal", UiStyle.flat_box(Color(UiStyle.NIGHT_SHADOW, 0.6), UiStyle.STONE_DARK, 1, 6))
	b.add_theme_color_override("font_color", UiStyle.STONE_LIGHT)

## Sekme düğmesi: daha dar iç boşluk (renkler temadaki düğmeyle aynı).
static func _compact_tab(b: Button) -> void:
	for st in [["normal", UiStyle.STONE_DARK, UiStyle.INK], ["hover", UiStyle.STONE_MID, UiStyle.INK],
			["pressed", UiStyle.DUSK_SHADOW, UiStyle.LAMP], ["disabled", UiStyle.NIGHT_SHADOW, UiStyle.INK]]:
		var sb := UiStyle.flat_box(st[1], st[2], 1, 6)
		sb.content_margin_left = TAB_PAD
		sb.content_margin_right = TAB_PAD
		b.add_theme_stylebox_override(st[0], sb)

func _build_units_page(page: VBoxContainer) -> void:
	_pop_box = VBoxContainer.new()
	_pop_box.add_theme_constant_override("separation", 3)
	page.add_child(_pop_box)
	# Özet: roller tek satırda (ikon + sayı), altında toplam ve yaralı/aç.
	_role_labels = HFlowContainer.new()
	_role_labels.add_theme_constant_override("h_separation", 14)
	_pop_box.add_child(_role_labels)
	var sum_row := HBoxContainer.new()
	sum_row.add_theme_constant_override("separation", 14)
	_pop_box.add_child(sum_row)
	_pop_count_label = UiStyle.make_label("", UiStyle.BONE)
	sum_row.add_child(_pop_count_label)
	_status_label = UiStyle.make_label("")
	sum_row.add_child(_status_label)
	# Dönüşüm düğmeleri UnitManager.ROLE_CHANGES'e göre (işçi↔asker, işçi→mühendis).
	var swap_row := HBoxContainer.new()
	swap_row.add_theme_constant_override("separation", 6)
	_pop_box.add_child(swap_row)
	for from_role in UnitManager.ROLE_CHANGES:
		for to_role in UnitManager.ROLE_CHANGES[from_role]:
			var b := UiStyle.make_button("%s → %s" % [UiStyle.role_name(from_role), UiStyle.role_name(to_role)], 120)
			b.set_meta(&"swap", [from_role, to_role])
			b.pressed.connect(_on_swap_pressed.bind(from_role, to_role))
			swap_row.add_child(b)
			_swap_buttons.append(b)
			_swaps.append([from_role, to_role])
	_barracks_label = UiStyle.label_t("Asker eğitmek için Kışla gerekli", UiStyle.STONE_LIGHT)
	_barracks_label.visible = false
	_pop_box.add_child(_barracks_label)
	_stand_hint = UiStyle.label_t("Roller binalardan verilir: ilk silah Karargâh'ta, sonrakiler Kışla'da; alet Mühendislik Atölyesi'nde", UiStyle.STONE_LIGHT)
	_stand_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stand_hint.visible = false
	_pop_box.add_child(_stand_hint)
	_build_settlement_section(page)

## B1: yerleşim bölümü (Birlikler sekmesinin altında).
func _build_settlement_section(page: VBoxContainer) -> void:
	page.add_child(_section("Yerleşim"))  # i18n
	# HUD'da durmayan bilgiler (KARARLAR 94): gün ve saat, bulunulan bölge, bugünün ve yarının havası.
	_time_label = UiStyle.make_label("")
	page.add_child(_time_label)
	var wrow := HBoxContainer.new()
	wrow.add_theme_constant_override("separation", 4)
	page.add_child(wrow)
	_weather_icon = UiIcons.make_icon(UiIcons.icon(&"weather_clear"))
	wrow.add_child(_weather_icon)
	_weather_label = UiStyle.make_label("")
	_weather_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wrow.add_child(_weather_label)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 4)
	page.add_child(hrow)
	_horde_icon = UiIcons.make_icon(UiIcons.icon(&"zombie"))
	hrow.add_child(_horde_icon)
	_horde_label = UiStyle.make_label("")
	_horde_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hrow.add_child(_horde_label)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 4)
	page.add_child(mrow)
	_morale_icon = UiIcons.make_icon(UiIcons.icon(&"morale_normal"))
	mrow.add_child(_morale_icon)
	var mcol := VBoxContainer.new()
	mcol.add_theme_constant_override("separation", 0)
	mcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mrow.add_child(mcol)
	_morale_label = UiStyle.make_label("")
	mcol.add_child(_morale_label)
	_morale_effect_label = UiStyle.make_label("", UiStyle.BONE)
	mcol.add_child(_morale_effect_label)
	page.add_child(UiStyle.label_t("Son olaylar", UiStyle.STONE_LIGHT))
	_recent_box = VBoxContainer.new()
	_recent_box.add_theme_constant_override("separation", 0)
	page.add_child(_recent_box)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 4)
	page.add_child(prow)
	prow.add_child(UiIcons.make_icon(UiIcons.icon(&"population")))
	_pop_line = UiStyle.make_label("")
	_pop_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(_pop_line)
	var irow := HBoxContainer.new()
	irow.add_theme_constant_override("separation", 4)
	page.add_child(irow)
	irow.add_child(UiIcons.make_icon(UiIcons.icon(&"infected")))
	var ih := UiStyle.label_t("Enfekte birlikler", UiStyle.LAMP)
	ih.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	irow.add_child(ih)
	_infected_box = VBoxContainer.new()
	_infected_box.add_theme_constant_override("separation", 0)
	page.add_child(_infected_box)

## Bölüm başlığı: küçük sarı yazı ve yanında ince çizgi (büyük başlık yerine).
static func _section(key: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(UiStyle.label_t(key, UiStyle.LAMP))
	var line := ColorRect.new()
	line.color = UiStyle.STONE_DARK
	line.custom_minimum_size = Vector2(0, 1)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	return row

## B1: Ekipman sayfası (KARARLAR 60).
func _build_equipment_page(page: VBoxContainer) -> void:
	_equip_header = UiStyle.make_label("", UiStyle.LAMP)
	page.add_child(_equip_header)
	_equip_list = VBoxContainer.new()
	_equip_list.add_theme_constant_override("separation", 4)
	_equip_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(_equip_list)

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

## Y1: dil değişince sabit metinler, dönüşüm düğmeleri ve içerik yeniden çevrilir.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		UiStyle.retranslate(self)
		for b in _swap_buttons:
			var pair: Array = b.get_meta(&"swap")
			b.text = "%s → %s" % [UiStyle.role_name(pair[0]), UiStyle.role_name(pair[1])]
		_quest_page.retranslate()
		_research_page.retranslate()
		if _open:
			refresh()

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
	UiStyle.set_key(_save_label, "")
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

## W: yönetim ekranını kapatıp duraklatma menüsünü açar.
func _on_pause_pressed() -> void:
	close()
	EventBus.pause_menu_requested.emit()

func pause_button() -> Button:
	return _pause_button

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
	_refresh_quests()
	_refresh_research()
	_refresh_settlement(true)
	_refresh_equipment(true)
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
	_pop_count_label.text = tr("Toplam: %d") % total
	for c in _role_labels.get_children():
		_role_labels.remove_child(c)
		c.queue_free()
	# Dört rol her zaman listelenir (sayısı 0 olsa da); bilinmeyen rol sayısı > 0 ise eklenir.
	var roles: Array = UnitManager.ROLES.duplicate()
	for role in counts:
		if not roles.has(role) and int(counts[role]) > 0:
			roles.append(role)
	for role in roles:
		var rrow := HBoxContainer.new()
		rrow.add_theme_constant_override("separation", 4)
		rrow.add_child(UiIcons.make_icon(UiIcons.role_icon(role)))
		var rl := UiStyle.make_label("%s: %d" % [UiStyle.role_name(role), int(counts.get(role, 0))])
		rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rrow.add_child(rl)
		_role_labels.add_child(rrow)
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
		_status_label.text = tr("Yaralı: %d    Aç: %d") % [injured, hungry]
		_status_label.add_theme_color_override("font_color", UiStyle.BAD if (injured > 0 or hungry > 0) else UiStyle.BONE)
	for i in _swaps.size():
		_swap_buttons[i].visible = allow_role_swaps
		_swap_buttons[i].disabled = not um.can_change_role(_swaps[i][0], _swaps[i][1])
	# A2: işçi → asker için Kışla gerekiyorsa nedeni yazılır.
	_barracks_label.visible = allow_role_swaps and is_inside_tree() and int(counts.get(Const.ROLE_WORKER, 0)) > 0 \
			and not Barracks.soldier_training_allowed(get_tree()) and not um.can_change_role(Const.ROLE_WORKER, Const.ROLE_SOLDIER)
	_stand_hint.visible = not allow_role_swaps

func _on_swap_pressed(from_role: StringName, to_role: StringName) -> void:
	var um := unit_manager()
	if um == null or not um.can_change_role(from_role, to_role):
		_refresh_population()
		return
	um.change_role(from_role, to_role)
	_refresh_population()

# --- B1: yerleşim bölümü ---
## Bu gecenin ve yarın gecenin sürüsü; sayılar Telsiz Yükselticisi ister.
func _refresh_horde() -> void:
	var wm := get_tree().get_first_node_in_group(WaveManager.GROUP) as WaveManager
	_horde_icon.get_parent().visible = wm != null
	if wm == null:
		return
	var tonight := wm.is_big_tonight()
	var tomorrow := not wm.final_due() and wm.is_big_tomorrow()
	var counts := wm.next_wave_counts()
	_horde_icon.texture = UiIcons.icon(&"horde" if tonight or tomorrow else &"zombie")
	_horde_label.text = tr("Bu gece: %s · Yarın gece: %s") % [_horde_text(tonight, counts[0] + counts[1]), _horde_text(tomorrow, wm.tomorrow_count())]

static func _horde_text(big: bool, count: int) -> String:
	var kind := UiStyle.tx("büyük sürü") if big else UiStyle.tx("sıradan sürü")
	return UiStyle.tx("%s (%d zombi)") % [kind, count] if Equipment.has(WaveArrows.RADIO) else kind

func _refresh_settlement(force := false) -> void:
	if not _open and not force:
		return
	var clock := UiStyle.format_clock(DayNightManager.clock_hours())
	var phase := tr("Gece") if DayNightManager.is_night() else tr("Gündüz")
	var region: Variant = RegionManager.current_region
	if is_instance_valid(region):  # önceki sahneden kalmış başvuru yok sayılır
		_time_label.text = tr("Gün %d · %s · %s · Bölge: %s") % [DayNightManager.day, clock, phase, tr((region as Region).display_name)]
	else:
		_time_label.text = tr("Gün %d · %s · %s") % [DayNightManager.day, clock, phase]
	_weather_icon.texture = UiIcons.icon(Hud.WEATHER_ICONS.get(Weather.current, &"weather_clear"))
	_weather_label.text = tr("Bugün: %s · Yarın: %s") % [Hud.weather_name(Weather.current), Hud.weather_name(Weather.forecast)]
	_refresh_horde()
	var tier := Settlement.morale_tier()
	_morale_icon.texture = UiIcons.icon(Hud.MORALE_ICONS.get(tier, &"morale_normal"))
	_morale_label.text = tr("Moral: %d (%s)") % [roundi(Settlement.morale), Hud.morale_tier_name(tier)]
	_morale_label.add_theme_color_override("font_color", Hud.morale_color(tier))
	_morale_effect_label.text = morale_effect_text(tier)
	for c in _recent_box.get_children():
		_recent_box.remove_child(c)
		c.queue_free()
	var events := recent_event_lines()
	for e: Array in events:
		_recent_box.add_child(UiStyle.make_label(e[0], e[1]))
	if events.is_empty():
		_recent_box.add_child(UiStyle.label_t("Henüz olay yok", UiStyle.STONE_LIGHT))
	var hq := Settlement.hq_level
	var pop := Settlement.population() if is_inside_tree() else 0
	var cap := Settlement.population_cap()
	_pop_line.text = tr("Nüfus: %d/%d · Karargâh Sv.%d") % [pop, cap, hq] if hq > 0 else tr("Nüfus: %d/%d · Karargâh yok") % [pop, cap]
	_pop_line.add_theme_color_override("font_color", UiStyle.LAMP if pop >= cap else UiStyle.PAPER)
	_refresh_infected()

## Moral kademesinin etkisi: "Etki: iş ×0.85, hasar ×0.9" (normalde "Etki yok").
static func morale_effect_text(tier: StringName) -> String:
	var cfg: SettlementConfig = Settlement.config
	if tier == Settlement.TIER_NORMAL or cfg == null:
		return UiStyle.tx("Etki yok")
	var work := cfg.work_mult_low if tier == Settlement.TIER_LOW else cfg.work_mult_high
	var dmg := cfg.damage_mult_low if tier == Settlement.TIER_LOW else cfg.damage_mult_high
	return UiStyle.tx("Etki: iş ×%s, hasar ×%s") % [str(snappedf(work, 0.01)), str(snappedf(dmg, 0.01))]

## Son moral olayları (en yeni üstte): [metin, renk]. Metin "+5: Kayıpsız bir gece (Gün 3)".
static func recent_event_lines() -> Array:
	var out: Array = []
	var list: Array = Settlement.recent
	for i in range(list.size() - 1, maxi(list.size() - 1 - RECENT_SHOWN, -1), -1):
		var e: Dictionary = list[i]
		var delta := float(e.get("delta", 0.0))
		var num := ("+%d" if delta >= 0.0 else "%d") % roundi(delta)
		out.append([UiStyle.tx("%s: %s (Gün %d)") % [num, UiStyle.tx(String(e.get("reason", ""))), int(e.get("day", 1))],
				UiStyle.GOOD if delta >= 0.0 else UiStyle.BAD])
	return out

func _refresh_infected() -> void:
	for c in _infected_box.get_children():
		_infected_box.remove_child(c)
		c.queue_free()
	var um := unit_manager()
	var list: Array = um.get_infected() if um != null and um.has_method("get_infected") else []
	for u in list:
		var row := infected_row_text(u)
		_infected_box.add_child(UiStyle.make_label(row[0], row[1]))
	if list.is_empty():
		_infected_box.add_child(UiStyle.label_t("Enfekte birlik yok", UiStyle.STONE_LIGHT))

## Enfekte birlik satırı: "Asker 1: 2 gün kaldı, tedavi ediliyor" ([metin, renk]).
static func infected_row_text(u: Node) -> Array:
	var days: int = u.infection_days_left() if u.has_method("infection_days_left") else -1
	var status := UiStyle.tx("doktor bekliyor")
	if u.get("cure_medicated") == true:
		status = UiStyle.tx("tedavi ediliyor")
	elif ResourceManager.get_amount(Const.RES_MEDICINE) <= 0:
		status = UiStyle.tx("ilaç yok")
	var color := UiStyle.BAD if days <= 1 else UiStyle.WARN
	if days == 1:
		return [UiStyle.tx("%s: yarın ölecek, %s") % [UiStyle.unit_label(u), status], color]
	return [UiStyle.tx("%s: %d gün kaldı, %s") % [UiStyle.unit_label(u), maxi(days, 0), status], color]

# --- B1: Ekipman ---
func _refresh_equipment(force := false) -> void:
	if not _open and not force:
		return
	for c in _equip_list.get_children():
		_equip_list.remove_child(c)
		c.queue_free()
	var cat := Equipment.catalog()
	var found := 0
	for d in cat:
		var owned := Equipment.has(d.id)
		if owned:
			found += 1
		_equip_list.add_child(_equipment_row(d, owned))
	_equip_header.text = tr("Bulunan ekipman: %d/%d") % [found, cat.size()]

func _equipment_row(d: EquipmentData, owned: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.set_meta(&"equipment", d.id)
	row.set_meta(&"owned", owned)
	var tex: Texture2D = d.icon if owned and d.icon != null else UiIcons.icon(&"unknown")
	var ic := UiIcons.make_icon(tex, 2)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_l := UiStyle.make_label(tr(d.display_name) if owned else "?", UiStyle.LAMP if owned else UiStyle.STONE_LIGHT)
	col.add_child(name_l)
	var desc := UiStyle.make_label(tr(d.description) if owned else tr("Gizli bir odada bulunabilir."), UiStyle.PAPER if owned else UiStyle.STONE_MID)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(desc)
	return row

func _refresh_resources() -> void:
	for type in _res_labels:
		var l: Label = _res_labels[type]
		var amount := ResourceManager.get_amount(type)
		var cap := ResourceManager.get_capacity(type)
		l.text = tr("%s: %d / %s") % [UiStyle.resource_name(type), amount, str(cap) if cap >= 0 else tr("sınırsız")]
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
	sites = sites.filter(func(n: Node) -> bool: return n.get("revealed") != false)  # açılmamış nokta listelenmez
	sites.sort_custom(func(a: Node, b: Node) -> bool: return a.global_position.x < b.global_position.x)
	for site in sites:
		var row := site_row_text(site)
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 4)
		var data = site.get("building_data")
		srow.add_child(UiIcons.make_icon(UiIcons.building_icon(data.id if data != null else &"")))
		var sl := UiStyle.make_label(row[0], row[1])
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		srow.add_child(sl)
		_site_list.add_child(srow)
	if sites.is_empty():
		_site_list.add_child(UiStyle.label_t("İnşa noktası yok", UiStyle.STONE_LIGHT))
	_refresh_upgrades(sites)

# --- Geliştirme (GDD 15.3, 8.3) ---
func _refresh_upgrades(sites: Array) -> void:
	for c in _upgrade_list.get_children():
		_upgrade_list.remove_child(c)
		c.queue_free()
	_upgrade_buttons.clear()
	var any := false
	for site in sites:
		if site.get("state") != 2 or not site.has_method("next_level_data") or site.get("building_data") == null:
			continue
		any = true
		_add_upgrade_row(site)
	if any:
		_upgrade_list.move_child(_upgrade_heading(), 0)

func _upgrade_heading() -> Control:
	var h := _section("Geliştirme")  # i18n
	_upgrade_list.add_child(h)
	return h

func _add_upgrade_row(site: Node) -> void:
	var data: BuildingData = site.building_data
	var level: int = site.level()
	var max_lv := data.max_level()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_upgrade_list.add_child(row)
	row.add_child(UiIcons.make_icon(UiIcons.building_icon(data.id)))
	var info := upgrade_info(site, false)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var label := UiStyle.make_label(info[0], info[1])
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(label)
	# X1: maliyet ikonlarla (eksik kaynak kırmızı)
	var ld: BuildingLevel = site.next_level_data()
	if ld != null and not site.is_upgrading():
		var cb := UiIcons.cost_box(ld.cost, "  " + tr("Maliyet:"), data.missing_resources(ld.cost))
		cb.add_child(UiIcons.make_icon(UiIcons.icon(&"upgrade")))
		col.add_child(cb)
	if level < max_lv:
		var b := UiStyle.button_t("Geliştir", 80)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = not site.can_upgrade()
		b.pressed.connect(_on_upgrade_pressed.bind(site))
		row.add_child(b)
		_upgrade_buttons.append(b)

func _on_upgrade_pressed(site: Node) -> void:
	if is_instance_valid(site) and site.can_upgrade():
		site.start_upgrade()
	_refresh_sites()
	_refresh_resources()

## Bir binanın geliştirme satırı: [metin, renk]. Seviye, sonraki seviye maliyeti/etkisi ve eksik neden.
## `with_cost` false ise maliyet metni yazılmaz (satır maliyeti ikonlarla ayrıca gösterir).
static func upgrade_info(site: Node, with_cost := true) -> Array:
	var data: BuildingData = site.building_data
	var side := UiStyle.tx("sol") if site.global_position.x < 0.0 else UiStyle.tx("sağ")
	var level: int = site.level()
	var head := UiStyle.tx("%s (%s) Sv.%d/%d") % [UiStyle.tx(data.display_name), side, level, data.max_level()]
	if site.is_upgrading():
		var pct := int(site.job.ratio() * 100.0) if site.job != null else 0
		return [UiStyle.tx("%s: geliştiriliyor %%%d") % [head, pct], UiStyle.WARN]
	var ld: BuildingLevel = site.next_level_data()
	if ld == null:
		return [UiStyle.tx("%s: en üst seviye") % head, UiStyle.GOOD]
	var text := UiStyle.tx("%s → Sv.%d\n  Maliyet: %s, etki: %s") % [head, level + 1, BuildingData.format_cost(ld.cost), level_effect_text(ld)]
	if not with_cost:
		text = UiStyle.tx("%s → Sv.%d\n  Etki: %s") % [head, level + 1, level_effect_text(ld)]
	var reason := upgrade_block_reason(site, ld)
	if reason != "":
		return [text + "\n  " + reason, UiStyle.BAD if site.is_inside_tree() else UiStyle.STONE_LIGHT]
	return [text, UiStyle.PAPER]

## Geliştirilemiyorsa neden (araştırma şartı, eksik kaynak), aksi hâlde "".
static func upgrade_block_reason(site: Node, ld: BuildingLevel) -> String:
	if ld.required_research != &"" and not ResearchManager.is_research_done(site.get_tree(), ld.required_research):
		return UiStyle.tx("%s araştırması gerekli") % ResearchManager.title_of(site.get_tree(), ld.required_research)
	var missing: Dictionary = site.building_data.missing_resources(ld.cost)
	if not missing.is_empty():
		return UiStyle.tx("%s eksik") % BuildingData.format_cost(missing)
	return ""

## Seviyenin 1. seviyeye göre etkileri: "can ×1.5, kapasite ×2" (1.0 olanlar yazılmaz).
static func level_effect_text(ld: BuildingLevel) -> String:
	var parts: PackedStringArray = []
	for e in [["can", ld.health_mult], ["üretim", ld.production_mult], ["kapasite", ld.capacity_mult], ["menzil", ld.range_mult]]:  # i18n
		if not is_equal_approx(float(e[1]), 1.0):
			parts.append("%s ×%s" % [UiStyle.tx(e[0]), str(snappedf(float(e[1]), 0.01))])
	return ", ".join(parts) if not parts.is_empty() else UiStyle.tx("yok")

func _refresh_quests() -> void:
	if _open:
		_quest_page.refresh()

func _refresh_research() -> void:
	if _open:
		_research_page.refresh()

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
	var name_text: String = UiStyle.tx(data.display_name) if data != null else UiStyle.tx("İnşa noktası")
	var side := UiStyle.tx("sol") if site.global_position.x < 0.0 else UiStyle.tx("sağ")
	var state: int = site.get("state")
	match state:
		1:
			var job = site.get("job")
			var pct := int(job.ratio() * 100.0) if job != null else 0
			return [UiStyle.tx("%s (%s): inşa ediliyor %%%d") % [name_text, side, pct], UiStyle.WARN]
		2:
			var b = site.get("building")
			if b is Generator and is_instance_valid(b):
				var g := b as Generator
				if g.powered:
					return [UiStyle.tx("%s (%s): tamam, %s") % [name_text, side, UiStyle.tx("çalışıyor, atölyeler +%%%d") % roundi((g.boost() - 1.0) * 100.0)], UiStyle.GOOD]
				return [UiStyle.tx("%s (%s): tamam, %s") % [name_text, side, UiStyle.tx("yakıt yok, durdu")], UiStyle.BAD]
			if b is ProductionBuilding and is_instance_valid(b):
				var st := production_status_text(b)
				return [UiStyle.tx("%s (%s): tamam, %s") % [name_text, side, st[0]], st[1]]
			return [UiStyle.tx("%s (%s): tamam") % [name_text, side], UiStyle.GOOD]
	var reason := build_block_reason(site)
	if reason != "":
		# Kilitli nokta soluk (henüz sırası gelmedi); kurulabilir ama şartı eksik nokta kırmızı.
		var locked: bool = site.has_method("is_locked") and site.is_locked()
		return ["%s (%s): %s" % [name_text, side, reason], UiStyle.STONE_MID if locked else UiStyle.BAD]
	return [UiStyle.tx("%s (%s): boş") % [name_text, side], UiStyle.STONE_LIGHT]

## Boş inşa noktası neden kurulamıyor? Ön şart bina yoksa "<Bina> gerekli", inşaatçı rolde birlik yoksa
## "<Rol> gerekli"; engel yoksa "".
static func build_block_reason(site: Node) -> String:
	var data = site.get("building_data")
	if data == null or not site.is_inside_tree():
		return ""
	var tree := site.get_tree()
	if site.has_method("needs_hq") and site.needs_hq():
		return UiStyle.tx("önce Karargâh'ı kur")
	if site.has_method("is_locked") and site.is_locked():  # X2: hikâye kilidi
		var why := String(site.get("locked_reason"))
		return UiStyle.tx("kilitli: %s") % UiStyle.tx(why if why != "" else "hikâyede ilerle")
	if data.has_method("prerequisite_met") and not data.prerequisite_met(tree):
		return UiStyle.tx("%s gerekli") % UiStyle.tx(data.prerequisite.display_name)
	var role: StringName = data.builder_role
	if role != &"":
		var um := tree.get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
		if um != null and um.has_method("get_counts") and int(um.get_counts().get(role, 0)) == 0:
			return UiStyle.tx("%s gerekli") % UiStyle.role_name(role)
	return ""

## Üretim binasının durum metni: [metin, renk], ör. "çalışıyor, işçi 2/2, parti %40".
static func production_status_text(b: ProductionBuilding) -> Array:
	var label := ""
	var color: Color = UiStyle.GOOD
	match b.get_status():
		ProductionBuilding.Status.WORKING:
			label = UiStyle.tx("çalışıyor")
		ProductionBuilding.Status.IDLE:
			label = UiStyle.tx("işçi bekliyor")
			color = UiStyle.STONE_LIGHT
		ProductionBuilding.Status.FULL:
			label = UiStyle.tx("depo dolu")
			color = UiStyle.LAMP
		ProductionBuilding.Status.NO_INPUT:
			label = UiStyle.tx("girdi yok")
			color = UiStyle.BAD
	return [UiStyle.tx("%s, işçi %d/%d, parti %%%d") % [label, b.active_workers(), b.jobs.size(), int(b.batch_ratio() * 100.0)], color]

## Bölge satırı: [metin, renk]. Kilitliyse açılma ipucu eklenir.
static func region_row_text(r: Region) -> Array:
	var data := RegionData.for_id(r.id)
	var name_text := UiStyle.tx(r.display_name) if r.display_name != "" else String(r.id)
	if r.is_unlocked:
		var here := RegionManager.current_region == r
		var open_text := UiStyle.tx("%s: açık (buradasın)") if here else UiStyle.tx("%s: açık")
		return [open_text % name_text, UiStyle.GOOD if here else UiStyle.PAPER]
	var hint := UiStyle.tx(data.unlock_hint) if data != null else ""
	if hint != "":
		return [UiStyle.tx("%s: kilitli — %s") % [name_text, hint], UiStyle.STONE_LIGHT]
	return [UiStyle.tx("%s: kilitli") % name_text, UiStyle.STONE_LIGHT]

# --- Kayıt ---
func _on_save_pressed() -> void:
	UiStyle.set_key(_save_label, "Kaydedildi" if SaveManager.save_game(SaveManager.SLOT_MANUAL) else "Kaydedilemedi")  # i18n

func _on_load_pressed() -> void:
	# Elle alınan kayıt; yoksa en yeni otomatik kayıt.
	var slot: StringName = SaveManager.SLOT_MANUAL if SaveManager.has_save(SaveManager.SLOT_MANUAL) else &""
	if not SaveManager.has_save(slot):
		UiStyle.set_key(_save_label, "Kayıt bulunamadı")
		return
	# Başarılıysa sahne yeniden yüklenir ve bu menü silinir; yalnızca hata yazısı gösterilebilir.
	if SaveManager.read_save(slot).is_empty():
		UiStyle.set_key(_save_label, "Kayıt okunamadı")
		return
	close()
	SaveManager.load_game(slot)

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

func upgrade_button_count() -> int:
	return _upgrade_buttons.size()

func upgrade_button(index: int) -> Button:
	return _upgrade_buttons[index]

func quest_page() -> QuestPage:
	return _quest_page

func research_page() -> ResearchPage:
	return _research_page

func site_row_count() -> int:
	return _site_list.get_child_count()

func region_row_label(index: int) -> String:
	return (_region_list.get_child(index) as Label).text

func region_row_count() -> int:
	return _region_list.get_child_count()

func status_text() -> String:
	return _status_label.text if _status_label.visible else ""

func site_row_label(index: int) -> String:
	var row := _site_list.get_child(index)
	if row is Label:
		return (row as Label).text
	for c in row.get_children():
		if c is Label:
			return (c as Label).text
	return ""

## X1: yönetim ekranındaki dolu ikon sayısı (açık sekmelerden bağımsız, tüm sayfalar).
func icon_count() -> int:
	return UiIcons.count_icons(_panel)

func resource_line(type: StringName) -> String:
	var l: Label = _res_labels.get(type)
	return l.text if l != null else ""

func role_line_count() -> int:
	return _role_labels.get_child_count()

func panel_rect() -> Rect2:
	return Rect2(_panel.position, _panel.size)

# --- B1: testler için ---
func time_line() -> String:
	return _time_label.text

func weather_line() -> String:
	return _weather_label.text

func horde_line() -> String:
	return _horde_label.text

func morale_line() -> String:
	return _morale_label.text

func morale_effect_line() -> String:
	return _morale_effect_label.text

func recent_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for c in _recent_box.get_children():
		out.append((c as Label).text)
	return out

func population_line() -> String:
	return _pop_line.text

func infected_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for c in _infected_box.get_children():
		out.append((c as Label).text)
	return out

func barracks_reason_visible() -> bool:
	return _barracks_label.visible

func equipment_header_text() -> String:
	return _equip_header.text

## Ekipman satırları: [{id, owned, name, description}].
func equipment_rows() -> Array:
	var out: Array = []
	for row in _equip_list.get_children():
		var col: VBoxContainer = row.get_child(1)
		out.append({"id": row.get_meta(&"equipment"), "owned": row.get_meta(&"owned"),
			"name": (col.get_child(0) as Label).text, "description": (col.get_child(1) as Label).text,
			"icon": (row.get_child(0) as TextureRect).texture})
	return out

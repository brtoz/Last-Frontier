class_name ManagementMenu
extends Control
## Yönetim ekranı (GDD 15.2-15.4). Dört sekme (KARARLAR 110):
## - Birlikler: roller, yaralı/aç, kaynak miktarı ve kapasitesi, yerleşim (gün, hava, sürü, moral ve son olaylar, nüfus
##   sınırı, enfekte birlikler), çalışan atölyeler ve jeneratör, bulunan ekipman.
## - Görevler (`QuestPage`): görevler, bölgeler, belgeler.
## - Araştırma (`ResearchPage`): bütün ağaç. Masanın yanındaki balonda ilk üç öneri durur (`ResearchBalloon`).
## - Ayarlar ve Kayıt: kaydet, yükle, ana menüye dönüş ve ayarlar (`SettingsForm`).
## İnşaat ve geliştirme sahadadır: noktanın yanında bedel yuvaları, etki ve engel yazar (`BuildSite`).
## Açıkken oyun duraklar (process_mode = ALWAYS).
## `open_menu` eylemi BIRAKILDIĞINDA açılıp kapanır: A'nın menü butonu, bırakma olayını
## kendi durumunu temizledikten sonra yollar; basma anında duraklatmak butonu takılı bırakırdı.

signal opened
signal closed

const TAB_UNITS := &"units"
const TAB_QUESTS := &"quests"
const TAB_RESEARCH := &"research"
const TAB_SETTINGS := &"settings"
const TABS := [
	[TAB_UNITS, "Birlikler"],  # i18n
	[TAB_QUESTS, "Görevler"],  # i18n
	[TAB_RESEARCH, "Araştırma"],  # i18n
	[TAB_SETTINGS, "Ayarlar ve Kayıt"],  # i18n
]
## B1: Settlement.recent'te gösterilecek en çok olay sayısı (en yeni üstte).
const RECENT_SHOWN := 5
## B1: A1'in moral olay nedenleri (`MoraleEventsConfig.reason_*`, Türkçe kaynak metin). Burada yalnızca
## çeviri anahtarı olarak çıkarılsınlar diye listelenir; ekrana `tr(reason)` ile basılır.
const MORALE_REASONS := ["Bir hayatta kalan öldü", "Bir hayatta kalan kampa kaçtı", "Yiyecek yetmedi", "Kayıpsız bir gece",  # i18n
	"Bir hayatta kalan kurtarıldı", "Bir görev tamamlandı", "Yağmurlu gün"]  # i18n
## Sekme düğmelerinin iç boşluğu (dört sekme ve Kapat dar ekrana sığsın).
const TAB_PAD := 3
## Kendi kaydırma alanını yöneten sekmeler (sayfa nesnesi doğrudan eklenir).
const SELF_SCROLLING := [TAB_QUESTS, TAB_RESEARCH]
const MAX_PANEL_WIDTH := 560.0
## Mühimmat bu değerin altındayken kaynak satırı uyarı renginde görünür (HUD ile aynı).
const AMMO_LOW := HudUnlocks.AMMO_LOW
## Kapat düğmesinin sekmelerden ayrıldığı boşluk.
const CLOSE_GAP := 8.0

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
var _res_labels: Dictionary = {}
var _production_box: VBoxContainer
var _production_list: VBoxContainer
var _upgrade_box: VBoxContainer
var _upgrade_list: VBoxContainer
var _settings_form: SettingsForm
var _quest_page: QuestPage
var _research_page: ResearchPage
var _close_button: Button
var _main_menu_button: Button
var _save_button: Button
var _load_button: Button
## "Yükle"ye bir kez basıldı: ikinci basış yükler. Ekran kapanınca ya da sekme değişince söner.
var _load_armed := false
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
	EventBus.region_unlocked.connect(func(_r: Node) -> void: _refresh_quests())
	EventBus.quest_started.connect(func(_q: StringName) -> void: _refresh_quests())
	EventBus.quest_progressed.connect(func(_q: StringName, _p: int, _g: int) -> void: _refresh_quests())
	EventBus.quest_completed.connect(func(_q: StringName) -> void: _refresh_quests())
	EventBus.quest_failed.connect(func(_q: StringName) -> void: _refresh_quests())
	EventBus.document_found.connect(func(_d: StringName) -> void: _refresh_quests())
	EventBus.research_started.connect(func(_r: StringName) -> void: _refresh_research())
	EventBus.research_completed.connect(func(_r: StringName) -> void: _refresh_research())
	EventBus.game_over.connect(func(_s: Dictionary) -> void: close())
	EventBus.research_menu_requested.connect(open_tab.bind(TAB_RESEARCH))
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
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(CLOSE_GAP, 0)
	tab_row.add_child(gap)
	_close_button = UiStyle.button_t("Kapat", 64)
	_close_button.pressed.connect(close)
	tab_row.add_child(_close_button)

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
	_build_settings_page(_pages[TAB_SETTINGS])
	select_tab(TAB_UNITS)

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
	_build_resource_section(page)
	_build_settlement_section(page)
	_production_box = VBoxContainer.new()
	_production_box.add_theme_constant_override("separation", 3)
	page.add_child(_production_box)
	_production_box.add_child(_section("Üretim"))  # i18n
	_production_list = VBoxContainer.new()
	_production_list.add_theme_constant_override("separation", 3)
	_production_box.add_child(_production_list)
	_upgrade_box = VBoxContainer.new()
	_upgrade_box.add_theme_constant_override("separation", 3)
	page.add_child(_upgrade_box)
	_upgrade_box.add_child(_section("Sonraki seviyeler"))  # i18n
	_upgrade_list = VBoxContainer.new()
	_upgrade_list.add_theme_constant_override("separation", 3)
	_upgrade_box.add_child(_upgrade_list)
	_build_equipment_section(page)

## Kaynakların miktarı ve kapasitesi, simgeleriyle yan yana.
func _build_resource_section(page: VBoxContainer) -> void:
	page.add_child(_section("Kaynaklar"))  # i18n
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	page.add_child(flow)
	for type in shown_resources:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(UiIcons.make_icon(UiIcons.resource_icon(type)))
		var l := UiStyle.make_label("")
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		flow.add_child(row)
		_res_labels[type] = l

## Ayarlar ve Kayıt sekmesi: üstte kayıt düğmeleri ve sonucu, altında ayarlar.
func _build_settings_page(page: VBoxContainer) -> void:
	page.add_theme_constant_override("separation", 6)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	page.add_child(row)
	_save_button = UiStyle.button_t("Kaydet")
	_save_button.pressed.connect(_on_save_pressed)
	_load_button = UiStyle.button_t("Yükle")
	_load_button.pressed.connect(_on_load_pressed)
	_main_menu_button = UiStyle.button_t("Kaydet ve Ana Menü")
	_main_menu_button.pressed.connect(_on_main_menu_pressed)
	for b: Button in [_save_button, _load_button, _main_menu_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	_save_label = UiStyle.label_t("", UiStyle.WARN)
	_save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(_save_label)
	_settings_form = SettingsForm.new()
	page.add_child(_settings_form)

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

## B1: bulunan ekipman (KARARLAR 60).
func _build_equipment_section(page: VBoxContainer) -> void:
	var head := _section("")
	_equip_header = head.get_child(0) as Label
	page.add_child(head)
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
		_settings_form.retranslate()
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
	_load_armed = false
	_settings_form.clear_hint()
	_settings_form.refresh()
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

## Doğrudan bir sekmede açar (araştırma balonundaki "Tümü").
func open_tab(id: StringName) -> void:
	open()
	if _open:
		select_tab(id)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_released(&"open_menu"):
		toggle()
		get_viewport().set_input_as_handled()

# --- Sekmeler ---
func select_tab(id: StringName) -> void:
	_tab = id
	_load_armed = false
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
	_refresh_production()
	_refresh_upgrades()
	_refresh_quests()
	_refresh_research()
	_refresh_settlement(true)
	_refresh_equipment(true)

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
	elif is_instance_valid(u.get("caretaker")):
		status = UiStyle.tx("ilaçsız, yavaş iyileşiyor")
	var color := UiStyle.BAD if days <= 1 else UiStyle.WARN
	if days == 1:
		return [UiStyle.tx("%s: yarın ölebilir, %s") % [UiStyle.unit_label(u), status], color]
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
		if Equipment.has(d.id):
			found += 1
			_equip_list.add_child(_equipment_row(d))
	if found < cat.size():
		_equip_list.add_child(UiStyle.label_t("Kalanlar gizli odalarda bulunur.", UiStyle.STONE_LIGHT))
	_equip_header.text = tr("Bulunan ekipman: %d/%d") % [found, cat.size()]

func _equipment_row(d: EquipmentData) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.set_meta(&"equipment", d.id)
	var tex: Texture2D = d.icon if d.icon != null else UiIcons.icon(&"unknown")
	var ic := UiIcons.make_icon(tex, 2)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var name_l := UiStyle.make_label(tr(d.display_name), UiStyle.LAMP)
	col.add_child(name_l)
	var desc := UiStyle.make_label(tr(d.description))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(desc)
	return row

func _refresh_resources() -> void:
	# HUD'da henüz belirmemiş kaynak (KARARLAR 94) burada da yazılmaz.
	var hud := get_tree().get_first_node_in_group(Hud.GROUP) as Hud if is_inside_tree() else null
	for type in _res_labels:
		var l: Label = _res_labels[type]
		(l.get_parent() as Control).visible = hud == null or not HudUnlocks.KEYS.has(type) or hud.unlocks.is_shown(type)
		var amount := ResourceManager.get_amount(type)
		var cap := ResourceManager.get_capacity(type)
		l.text = tr("%s: %d / %s") % [UiStyle.resource_name(type), amount, str(cap) if cap >= 0 else tr("sınırsız")]
		var color: Color = UiStyle.resource_color(type)
		if cap >= 0 and amount >= cap:
			color = UiStyle.LAMP
		if type == Const.RES_AMMO and amount < AMMO_LOW:
			color = UiStyle.BAD
		l.add_theme_color_override("font_color", color)

## Kurulu atölyeler ve jeneratör; ikisi de yoksa bölüm görünmez.
func _refresh_production() -> void:
	for c in _production_list.get_children():
		_production_list.remove_child(c)
		c.queue_free()
	var sites := get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES).filter(func(n: Node) -> bool: return not production_row_text(n).is_empty())
	sites.sort_custom(func(a: BuildSite, b: BuildSite) -> bool: return a.global_position.x < b.global_position.x)
	_production_box.visible = not sites.is_empty()
	for site: BuildSite in sites:
		var text := production_row_text(site)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(UiIcons.make_icon(UiIcons.building_icon(site.building_data.id)))
		var l := UiStyle.make_label(text[0], text[1])
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		_production_list.add_child(row)

## Sahada kısaltılan bilgi: kurulu binaların sonraki seviyesi, getirisi ve gereken araştırma (aynı satır bir kez).
func _refresh_upgrades() -> void:
	for c in _upgrade_list.get_children():
		_upgrade_list.remove_child(c)
		c.queue_free()
	var seen := {}
	for n in get_tree().get_nodes_in_group(Const.GROUP_BUILD_SITES):
		var text := upgrade_row_text(n)
		if text == "" or seen.has(text):
			continue
		seen[text] = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		row.add_child(UiIcons.make_icon(UiIcons.building_icon((n as BuildSite).building_data.id)))
		var l := UiStyle.make_label(text)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		_upgrade_list.add_child(row)
	_upgrade_box.visible = not seen.is_empty()

## "Odun Atölyesi Sv.2: can ×1.2, üretim ×1.4 (önce araştır: …)"; geliştirilecek seviyesi olmayan noktada boş.
static func upgrade_row_text(site: Node) -> String:
	var s := site as BuildSite
	var ld := s.next_level_data() if s != null and s.state == BuildSite.State.BUILT else null
	if ld == null:
		return ""
	var text := UiStyle.tx("%s Sv.%d") % [UiStyle.tx(s.building_data.display_name), s.level() + 1]
	var effect := s.next_level_effect()
	if effect != "":
		text += ": " + effect
	if ld.required_research != &"" and not ResearchManager.is_research_done(s.get_tree(), ld.required_research):
		text += " " + UiStyle.tx("(önce araştır: %s)") % ResearchManager.title_of(s.get_tree(), ld.required_research)
	return text

func _refresh_quests() -> void:
	if _open:
		_quest_page.refresh()

func _refresh_research() -> void:
	if _open:
		_research_page.refresh()

## Üreten binanın ya da jeneratörün satırı: [metin, renk]; başka noktada boş.
static func production_row_text(site: Node) -> Array:
	var s := site as BuildSite
	if s == null or s.state != BuildSite.State.BUILT or not is_instance_valid(s.building):
		return []
	var st: Array = []
	if s.building is Generator:
		var g := s.building as Generator
		st = [UiStyle.tx("çalışıyor, atölyeler +%%%d") % roundi((g.boost() - 1.0) * 100.0), UiStyle.GOOD] if g.powered \
				else [UiStyle.tx("yakıt yok, durdu"), UiStyle.BAD]
	elif s.building is ProductionBuilding:
		st = production_status_text(s.building as ProductionBuilding)
	else:
		return []
	var side := UiStyle.tx("sol") if s.global_position.x < 0.0 else UiStyle.tx("sağ")
	return ["%s (%s): %s" % [UiStyle.tx(s.building_data.display_name), side, st[0]], st[1]]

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

# --- Kayıt ---
func _on_save_pressed() -> void:
	_load_armed = false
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
	if not _load_armed:
		_load_armed = true
		UiStyle.set_key(_save_label, "Kaydedilmeyen ilerleme silinir. Yüklemek için yeniden bas")
		return
	close()
	SaveManager.load_game(slot)

func _on_main_menu_pressed() -> void:
	if not SaveManager.save_game():
		UiStyle.set_key(_save_label, "Kaydedilemedi")
		return
	_open = false
	visible = false
	App.go_main_menu()

func save_label_text() -> String:
	return _save_label.text

func save_button() -> Button:
	return _save_button

func load_button() -> Button:
	return _load_button

func main_menu_button() -> Button:
	return _main_menu_button

func settings_form() -> SettingsForm:
	return _settings_form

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

func quest_page() -> QuestPage:
	return _quest_page

func research_page() -> ResearchPage:
	return _research_page

func status_text() -> String:
	return _status_label.text if _status_label.visible else ""

## X1: yönetim ekranındaki dolu ikon sayısı (açık sekmelerden bağımsız, tüm sayfalar).
func icon_count() -> int:
	return UiIcons.count_icons(_panel)

func resource_line(type: StringName) -> String:
	var l: Label = _res_labels.get(type)
	return l.text if l != null else ""

func resource_shown(type: StringName) -> bool:
	return _res_labels.has(type) and ((_res_labels[type] as Label).get_parent() as Control).visible

func is_production_shown() -> bool:
	return _production_box.visible

func production_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for row in _production_list.get_children():
		out.append((row.get_child(1) as Label).text)
	return out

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

## Bulunan ekipmanın satırları: [{id, name, description, icon}].
func equipment_rows() -> Array:
	var out: Array = []
	for row in _equip_list.get_children():
		if row.has_meta(&"equipment"):
			var col: VBoxContainer = row.get_child(1)
			out.append({"id": row.get_meta(&"equipment"), "name": (col.get_child(0) as Label).text,
				"description": (col.get_child(1) as Label).text, "icon": (row.get_child(0) as TextureRect).texture})
	return out

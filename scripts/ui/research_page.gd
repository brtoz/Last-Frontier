class_name ResearchPage
extends VBoxContainer
## Araştırma ekranı sayfası: dallara göre teknoloji ağacı (ResearchManager). Her araştırma bir satır:
## ad, durum (renkle: kilitli/uygun/sürüyor/bitti), maliyet, süre; uygunsa "Başlat", sürüyorsa "İptal".
## Üstte aktif araştırmanın ilerleme çubuğu; Araştırma Masası yoksa uyarı.

const STATUS_COLORS := {
	ResearchManager.Status.LOCKED: UiStyle.STONE_MID,
	ResearchManager.Status.AVAILABLE: UiStyle.PAPER,
	ResearchManager.Status.ACTIVE: UiStyle.LAMP,
	ResearchManager.Status.DONE: UiStyle.GOOD,
}
const STATUS_NAMES := {
	ResearchManager.Status.LOCKED: "kilitli",  # i18n
	ResearchManager.Status.AVAILABLE: "uygun",  # i18n
	ResearchManager.Status.ACTIVE: "sürüyor",  # i18n
	ResearchManager.Status.DONE: "bitti",  # i18n
}

var _warning: Label
var _active_label: Label
var _bar_back: ColorRect
var _bar_fill: ColorRect
var _scroll: ScrollContainer
var _list: VBoxContainer
## id → {status: Label, button: Button}
var _rows: Dictionary = {}
var _cancel_button: Button
const BAR_SIZE := Vector2(200, 8)

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)
	_warning = UiStyle.make_label("", UiStyle.BAD)
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_warning)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	add_child(head)
	_active_label = UiStyle.make_label("")
	_active_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_active_label)
	_bar_back = ColorRect.new()
	_bar_back.color = UiStyle.INK
	_bar_back.custom_minimum_size = BAR_SIZE
	_bar_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_bar_back)
	_bar_fill = ColorRect.new()
	_bar_fill.color = UiStyle.LAMP
	_bar_fill.position = Vector2(1, 1)
	_bar_fill.size = Vector2(0, BAR_SIZE.y - 2)
	_bar_back.add_child(_bar_fill)
	_cancel_button = UiStyle.button_t("İptal", 64)
	_cancel_button.pressed.connect(cancel_active)
	head.add_child(_cancel_button)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 3)
	_scroll.add_child(_list)

func _rm() -> ResearchManager:
	return ResearchManager.find(get_tree()) if is_inside_tree() else null

## Ağacı baştan kurar (ekran açılınca, araştırma başlayınca/bitince).
func refresh() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	var rm := _rm()
	if rm == null:
		_warning.text = tr("Araştırma sistemi yok")
		_active_label.text = ""
		_bar_back.visible = false
		_cancel_button.visible = false
		return
	for branch in rm.branches():
		var items := rm.research_in_branch(branch)
		if items.is_empty():
			continue
		_list.add_child(UiStyle.make_label(tr(ResearchTree.branch_title(branch)), UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE))
		for r in items:
			_add_row(rm, r)
	update_progress()

func _add_row(rm: ResearchManager, r: ResearchData) -> void:
	var st := rm.status(r.id)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_list.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	var title := UiStyle.make_label("%s  [%s]" % [tr(r.title), tr(STATUS_NAMES[st])], STATUS_COLORS[st], 11)
	col.add_child(title)
	var info := UiStyle.make_label(_info_text(rm, r, st), UiStyle.STONE_LIGHT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.visible = info.text != ""
	col.add_child(info)
	# X1: maliyet ikonlarla (eksik kaynak kırmızı) + süre
	var cost_box: HBoxContainer = null
	if st != ResearchManager.Status.DONE:
		var missing := {}
		for type in r.cost:
			if ResourceManager.get_amount(StringName(type)) < int(r.cost[type]):
				missing[type] = true
		cost_box = UiIcons.cost_box(r.cost, tr("Maliyet:"), missing)
		cost_box.add_child(UiStyle.make_label("  " + tr("süre %s") % UiStyle.format_duration(r.work_required), UiStyle.STONE_LIGHT))
		col.add_child(cost_box)
	var b := UiStyle.button_t("Başlat", 72)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(start_research.bind(r.id))
	b.visible = st == ResearchManager.Status.AVAILABLE
	b.disabled = not rm.can_start(r.id)
	row.add_child(b)
	_rows[r.id] = {"title": title, "info": info, "button": b, "cost": cost_box}

## Satırın alt metni: açıklama + maliyet/süre; başlatılamıyorsa neden (renkli değil, ayrı satır).
func _info_text(rm: ResearchManager, r: ResearchData, st: int) -> String:
	var parts: PackedStringArray = []
	if r.description != "":
		parts.append(tr(r.description))
	if st == ResearchManager.Status.AVAILABLE or st == ResearchManager.Status.LOCKED:
		var reason := rm.block_reason(r.id)
		if reason != "":
			parts.append("→ %s" % reason)
	return "\n".join(parts)

## Aktif araştırma çubuğu ve masa uyarısı (menü açıkken oyun duraklıdır; açılışta ve olaylarda çağrılır).
func update_progress() -> void:
	var rm := _rm()
	if rm == null:
		return
	var active := rm.active_data()
	_bar_back.visible = active != null
	_cancel_button.visible = active != null
	if active != null:
		_active_label.text = tr("Sürüyor: %s") % tr(active.title)
		_bar_fill.size.x = (BAR_SIZE.x - 2.0) * rm.active_progress()
		_active_label.add_theme_color_override("font_color", UiStyle.LAMP)
	else:
		_active_label.text = tr("Aktif araştırma yok")
		_active_label.add_theme_color_override("font_color", UiStyle.STONE_LIGHT)
	_warning.visible = not rm.has_desk()
	_warning.text = tr("Araştırma Masası yok: araştırma ilerlemez") if not rm.has_desk() else ""

## Y1: dil değişince sabit metinler yeniden çevrilir (liste `refresh()` ile yenilenir).
func retranslate() -> void:
	UiStyle.retranslate(self)

func start_research(id: StringName) -> void:
	var rm := _rm()
	if rm != null:
		rm.start(id)
	refresh()

func cancel_active() -> void:
	var rm := _rm()
	if rm != null:
		rm.cancel()
	refresh()

# --- Testler için ---
func row_ids() -> Array:
	return _rows.keys()

func row_button(id: StringName) -> Button:
	return _rows[id].button

func row_title(id: StringName) -> Label:
	return _rows[id].title

func row_info(id: StringName) -> String:
	return (_rows[id].info as Label).text

## X1: satırın maliyet ikonları (bitmiş araştırmada 0).
func row_cost_icons(id: StringName) -> int:
	var cb = _rows[id].cost
	return UiIcons.count_icons(cb) if cb != null else 0

func warning_text() -> String:
	return _warning.text if _warning.visible else ""

func progress_ratio() -> float:
	return _bar_fill.size.x / (BAR_SIZE.x - 2.0)

func cancel_button() -> Button:
	return _cancel_button

func active_text() -> String:
	return _active_label.text

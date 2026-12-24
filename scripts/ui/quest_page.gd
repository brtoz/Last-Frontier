class_name QuestPage
extends VBoxContainer
## Görev ekranı sayfası (GDD 15.4). İki alt sekme: "Görevler" (aktif ana görev + hedefleri, yan görevler,
## bölgeler, tamamlananlar) ve "Belgeler" (QuestManager.documents() listesi ve kaydırılabilir okuyucu).
## Yönetim ekranına sayfa olarak gömülür; `refresh()` ekran açılınca ve görev/belge sinyallerinde çağrılır.

const SUB_QUESTS := &"quests"
const SUB_DOCS := &"documents"

var _sub := SUB_QUESTS
var _sub_buttons: Dictionary = {}
var _quest_list: VBoxContainer
var _doc_page: VBoxContainer
var _doc_list: VBoxContainer
var _doc_title: Label
var _doc_text: Label
var _doc_scroll: ScrollContainer
var _doc_buttons: Array[Button] = []
var _quest_scroll: ScrollContainer
var _selected_doc: StringName = &""
var _region_labels: Array[Label] = []

func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	add_child(row)
	for t in [[SUB_QUESTS, "Görevler"], [SUB_DOCS, "Belgeler"]]:  # i18n
		var b := UiStyle.button_t(t[1])
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_sub.bind(t[0]))
		row.add_child(b)
		_sub_buttons[t[0]] = b

	_quest_scroll = ScrollContainer.new()
	_quest_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_quest_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_quest_scroll)
	_quest_list = VBoxContainer.new()
	_quest_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quest_list.add_theme_constant_override("separation", 3)
	_quest_scroll.add_child(_quest_list)

	_doc_page = VBoxContainer.new()
	_doc_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_doc_page.add_theme_constant_override("separation", 3)
	add_child(_doc_page)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(0, 76)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_doc_page.add_child(list_scroll)
	_doc_list = VBoxContainer.new()
	_doc_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_doc_list.add_theme_constant_override("separation", 2)
	list_scroll.add_child(_doc_list)
	_doc_title = UiStyle.make_label("", UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE)
	_doc_page.add_child(_doc_title)
	_doc_scroll = ScrollContainer.new()
	_doc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_doc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_doc_page.add_child(_doc_scroll)
	_doc_text = UiStyle.make_label("", UiStyle.PAPER, 11)
	_doc_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_doc_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_doc_text.custom_minimum_size.x = 200.0
	_doc_scroll.add_child(_doc_text)
	select_sub(SUB_QUESTS)

func select_sub(id: StringName) -> void:
	_sub = id
	_quest_scroll.visible = id == SUB_QUESTS
	_doc_page.visible = id == SUB_DOCS
	for key in _sub_buttons:
		(_sub_buttons[key] as Button).set_pressed_no_signal(key == id)

func current_sub() -> StringName:
	return _sub

func sub_button(id: StringName) -> Button:
	return _sub_buttons[id]

func _qm() -> QuestManager:
	return QuestManager.find(get_tree()) if is_inside_tree() else null

func refresh() -> void:
	_refresh_quests()
	_refresh_docs()

# --- Görevler ---
func _refresh_quests() -> void:
	_clear(_quest_list)
	var qm := _qm()
	if qm == null:
		_quest_list.add_child(UiStyle.label_t("Görev sistemi yok", UiStyle.STONE_LIGHT))
		_add_regions()
		return
	var active := qm.active_quests()
	var main_ids: Array[StringName] = []
	var side_ids: Array[StringName] = []
	for id in active:
		var q := qm.get_quest(id)
		if q != null and q.is_main:
			main_ids.append(id)
		else:
			side_ids.append(id)
	_add_heading("Ana görev")  # i18n
	if main_ids.is_empty():
		_quest_list.add_child(UiStyle.label_t("Etkin ana görev yok", UiStyle.STONE_LIGHT))
	for id in main_ids:
		_add_active_quest(qm, id, true)
	if not side_ids.is_empty():
		_add_heading("Yan görevler")  # i18n
		for id in side_ids:
			_add_active_quest(qm, id, false)
	_add_regions()
	var done := qm.completed_quests()
	if not done.is_empty():
		_add_heading("Tamamlananlar")  # i18n
		for id in done:
			var q := qm.get_quest(id)
			_quest_list.add_child(UiStyle.make_label("✓ %s" % (tr(q.title) if q != null else String(id)), UiStyle.GOOD))
	var failed := qm.failed_quests()
	if not failed.is_empty():
		_add_heading("Başarısız")  # i18n
		for id in failed:
			var q := qm.get_quest(id)
			_quest_list.add_child(UiStyle.make_label("✗ %s" % (tr(q.title) if q != null else String(id)), UiStyle.BAD))

## Bölgeler: açık olanlar, kilitlilerin nasıl açılacağı.
func _add_regions() -> void:
	_region_labels.clear()
	var regions := RegionManager.regions()
	if regions.is_empty():
		return
	_add_heading("Bölgeler")  # i18n
	for r in regions:
		var row := region_row_text(r)
		var l := UiStyle.make_label(row[0], row[1])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_quest_list.add_child(l)
		_region_labels.append(l)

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

func region_lines() -> PackedStringArray:
	return PackedStringArray(_region_labels.map(func(l: Label) -> String: return l.text))

func _add_heading(text: String) -> void:
	_quest_list.add_child(UiStyle.label_t(text, UiStyle.LAMP, UiStyle.TITLE_FONT_SIZE))

func _add_active_quest(qm: QuestManager, id: StringName, is_main: bool) -> void:
	var q := qm.get_quest(id)
	var title := tr(q.title) if q != null else String(id)
	_quest_list.add_child(UiStyle.make_label(title, UiStyle.PAPER if is_main else UiStyle.BONE, 12))
	if q != null and q.description != "":
		var d := UiStyle.make_label(tr(q.description), UiStyle.STONE_LIGHT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_quest_list.add_child(d)
	var p := qm.progress(id)
	var cur := int(p.get("objective", 0))
	# Hedefler: bitenler ✓, etkin olan ilerlemesiyle, sonrakiler soluk (sırayla etkinleşir).
	if q != null:
		for i in q.objectives.size():
			var o := q.objectives[i]
			var text := tr(o.description) if o.description != "" else String(o.type)
			if i < cur:
				_quest_list.add_child(UiStyle.make_label("  ✓ %s" % text, UiStyle.GOOD))
			elif i == cur:
				_quest_list.add_child(UiStyle.make_label("  ► %s" % objective_progress_text(text, int(p.get("progress", 0)), int(p.get("goal", 1))), UiStyle.LAMP))
			else:
				_quest_list.add_child(UiStyle.make_label("  · %s" % text, UiStyle.STONE_MID))
	# X1: kaynak ödülü ikonlarla
	if q != null and not q.current_reward().is_empty():
		var rb := UiIcons.cost_box(q.current_reward(), "  " + tr("Ödül:"), {}, "", UiStyle.GOOD)
		rb.name = "RewardBox"
		_quest_list.add_child(rb)

## "Kurtar" + 1/3 → "Kurtar 1/3"; hedef tek adımlıksa ilerleme yazılmaz.
static func objective_progress_text(text: String, progress: int, goal: int) -> String:
	return "%s %d/%d" % [text, progress, goal] if goal > 1 else text

# --- Belgeler ---
func _refresh_docs() -> void:
	_clear(_doc_list)
	_doc_buttons.clear()
	var qm := _qm()
	var docs: Array[DocumentData] = qm.documents() if qm != null else ([] as Array[DocumentData])
	var recs := _found_recordings()
	if docs.is_empty() and recs.is_empty():
		_doc_list.add_child(UiStyle.label_t("Henüz belge bulunmadı", UiStyle.STONE_LIGHT))
		_doc_title.text = ""
		_doc_text.text = ""
		_selected_doc = &""
		return
	var still_there := false
	for d in docs:
		if d.id == _selected_doc:
			still_there = true
		var b := UiStyle.make_button(tr(d.title) if d.title != "" else String(d.id))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(read_document.bind(d.id))
		_doc_list.add_child(b)
		_doc_buttons.append(b)
	# B2: bulunan ses kayıtları; dokununca altyazıyla çalar, dökümü okuyucuda görünür.
	for r in recs:
		var rb := UiStyle.make_button("▶ " + tr(r.title))
		rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rb.pressed.connect(listen_recording.bind(r.id))
		_doc_list.add_child(rb)
	if not still_there:
		_selected_doc = &""
		UiStyle.set_key(_doc_title, "Bir belge seç")
		_doc_text.text = ""

## Belgeyi okuyucuda açar.
func read_document(id: StringName) -> void:
	var qm := _qm()
	var d := qm.get_document(id) if qm != null else null
	if d == null:
		return
	_selected_doc = id
	UiStyle.set_key(_doc_title, d.title)
	_doc_text.text = tr(d.text)
	_doc_scroll.scroll_vertical = 0

## B2: ses kaydını çalar (RecordingPlayer) ve dökümünü okuyucuda gösterir.
func listen_recording(id: StringName) -> void:
	var lib := CutsceneLibrary.get_default()
	var r := lib.get_recording(id) if lib != null else null
	if r == null:
		return
	_selected_doc = &""
	UiStyle.set_key(_doc_title, r.title)
	_doc_text.text = RecordingPlayer.transcript(r)
	_doc_scroll.scroll_vertical = 0
	CutsceneDirector.play_recording(get_tree(), r)

static func _found_recordings() -> Array[RecordingData]:
	var lib := CutsceneLibrary.get_default()
	return lib.found_recordings() if lib != null else ([] as Array[RecordingData])

## Y1: dil değişince sabit metinler ve açık belge yeniden çevrilir (liste `refresh()` ile yenilenir).
func retranslate() -> void:
	UiStyle.retranslate(self)
	if _selected_doc != &"":
		var qm := _qm()
		var d := qm.get_document(_selected_doc) if qm != null else null
		if d != null:
			_doc_text.text = tr(d.text)

static func _clear(box: Control) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

# --- Testler için ---
func quest_lines() -> PackedStringArray:
	var out := PackedStringArray()
	for c in _quest_list.get_children():
		if c is Label:
			out.append((c as Label).text)
	return out

## X1: görev listesindeki ödül satırlarının ikon sayısı.
func reward_icon_count() -> int:
	var n := 0
	for c in _quest_list.get_children():
		if c.name.begins_with("RewardBox"):
			n += UiIcons.count_icons(c)
	return n

func document_count() -> int:
	return _doc_buttons.size()

func document_button(index: int) -> Button:
	return _doc_buttons[index]

func reader_title() -> String:
	return _doc_title.text

func reader_text() -> String:
	return _doc_text.text

func reader_scroll() -> ScrollContainer:
	return _doc_scroll

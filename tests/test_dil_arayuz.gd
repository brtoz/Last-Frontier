extends Node
## Y1. Dil: Altyapı ve Arayüz testleri.
## - İngilizcede ana menü, ayarlar, duraklatma, HUD, yönetim (tüm sekmeler, görev alt sekmeleri), araştırma,
##   araç, diyalog kutusu, final ve Game Over ekranında Türkçe arayüz metni kalmaması. Görünen her Label/Button
##   metni ya `en_ui.po`/`en_content.po`'daki bir çeviri (biçimli kalıplar dahil), ya sayı/ikon, ya da özel ad.
##   Veri metinleri (`.tres`) `en_content.po`'da henüz yoksa Y2'yi bekler: sayılır ve yazdırılır, hata değildir
##   (`STRICT_CONTENT` açılınca hata olur).
## - Dil değişimi açık ekranları yeniler; Türkçede eski görünüm aynı.
## - Taşma: İngilizcede 640x360, 780x360 (19.5:9) ve 480x360 (4:3) görüntüde metin kontrol genişliğini, kontrol
##   ekranı/kaydırma alanını aşmaz.
## - Çıkarma betiği eksik/fazla anahtar bulmuyor.

const Extract := preload("res://tools/i18n/extract.gd")
const ASPECTS: Array[Vector2i] = [Vector2i(640, 360), Vector2i(780, 360), Vector2i(480, 360)]
const TEST_SETTINGS := "user://y1_test_settings.cfg"
## Y2'nin en_content.po'su tamamlanınca (koordinatör birleştirdikten sonra) true yapılabilir.
const STRICT_CONTENT := true
## Çevrilmeyen özel adlar ve iki dilli metinler (MIMARI: özel adlar çevrilmez).
const SPECIAL: Array[String] = ["Son Sınır", "SON SINIR", "Ece", "Kemal", "Leyla", "Selim", "Erdem", "Denek 0",
	"SINIR-7", "Dil / Language", "Türkçe", "English", "FPS"]
const TR_LETTERS := "çğıöşüÇĞİÖŞÜ"

var failures := 0
var _values := {}
var _patterns: Array[RegEx] = []
var _content_keys: Array[String] = []
var _content_patterns: Array[RegEx] = []
var _pending_content := {}
var _old_path := ""
var _old_lang := ""

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func _frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func run() -> int:
	_old_path = Settings.path
	_old_lang = Settings.language
	Settings.path = TEST_SETTINGS
	_load_catalog()
	_test_extractor()
	await _test_menus_english()
	await _test_language_switch_menu()
	await _test_game_screens()
	await _test_turkish_unchanged()
	if not _pending_content.is_empty():
		print("[Y1] en_content.po'da henüz olmayan, ekranda görülen veri metni: %d (Y2 bekleniyor)" % _pending_content.size())
	# Geri yükle
	Settings.language = "tr"
	TranslationServer.set_locale("tr")
	DirAccess.remove_absolute(TEST_SETTINGS)
	Settings.path = _old_path
	Settings.language = _old_lang if _old_lang != "" else "tr"
	TranslationServer.set_locale(Settings.language)
	get_tree().paused = false
	return failures

func _set_lang(lang: String) -> void:
	Settings.set_language(lang)

# --- Katalog ---
func _load_catalog() -> void:
	for po_path in [Extract.UI_PO, Extract.CONTENT_PO]:
		var po := Extract.load_po(po_path)
		for k in po:
			var v := String(po[k])
			if v == "":
				continue
			_values[v] = true
			if v.contains("%"):
				_patterns.append(_pattern_regex(v))
	# Genel kalıplar (kodda çevrilmeyen birleştirmeler: liste, ok, rol sayısı, araştırma başlığı, ilerleme).
	for p in ["%s → %s", "%s: %d", "%s  [%s]", "%s (%s): %s", "%s ×%s", "%s %d/%d", "+%d %s", "%d %s", "%s: %s",
			"%s: %s (%s)", "%s (%s)", "%s - %s"]:
		_patterns.append(_pattern_regex(p))
	var ck := Extract.content_keys()
	for k in ck:
		_content_keys.append(String(k))
		if String(k).contains("%d") or String(k).contains("%s"):
			_content_patterns.append(_pattern_regex(String(k)))
	_content_keys.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length())

static func _pattern_regex(fmt: String) -> RegEx:
	var out := "^"
	var i := 0
	while i < fmt.length():
		var ch := fmt[i]
		if ch == "%" and i + 1 < fmt.length():
			var n := fmt[i + 1]
			if n == "%":
				out += "%"
			elif n == "d":
				out += "-?\\d+"
			else:
				out += "(.+?)"
			i += 2
			continue
		out += _re_escape(ch)
		i += 1
	return RegEx.create_from_string(out + "$")

static func _re_escape(ch: String) -> String:
	return "\\" + ch if "\\^$.|?*+()[]{}/-".contains(ch) else ch

# --- Metin denetimi ---
## Görünen metin İngilizce arayüzde kabul edilir mi? Hata nedeni ("" = uygun).
func text_problem(text: String) -> String:
	for line in text.split("\n"):
		var p := _line_problem(line)
		if p != "":
			# Çok satırlı kalıp (ör. geliştirme satırı) bütün olarak da denenir.
			if _matches(text.strip_edges()) and _residue_ok(text):
				return ""
			return p
	return ""

func _line_problem(raw: String) -> String:
	var t := raw.strip_edges()
	# Satır başı işaretleri (✓ ► · ✗ →) ve boşluk atılır.
	while t != "" and "✓►·✗→—".contains(t[0]):
		t = t.substr(1).strip_edges()
	if t == "" or not _has_letter(t):
		return ""
	if SPECIAL.has(t) or _values.has(t):
		return ""
	if _content_keys.has(t) or _content_patterns.any(func(re: RegEx) -> bool: return re.search(t) != null):
		_pending_content[t] = true
		return "" if not STRICT_CONTENT else "veri metni çevrilmemiş"
	if _matches(t):
		return "" if _residue_ok(t) else "kalıp içinde Türkçe kaldı"
	return "çeviri yok"

func _matches(t: String) -> bool:
	for re in _patterns:
		if re.search(t) != null:
			return true
	return false

## Özel adlar ve (Y2 bekleyen) veri metinleri çıkarıldıktan sonra Türkçe harf kalmamalı.
func _residue_ok(t: String) -> bool:
	var s := t
	for k in _content_keys:
		if s.contains(k):
			s = s.replace(k, "")
			_pending_content[k] = true
	for sp in SPECIAL:
		s = s.replace(sp, "")
	for ch in TR_LETTERS:
		if s.contains(ch):
			return false
	return true

static func _has_letter(t: String) -> bool:
	for i in t.length():
		var c := t.unicode_at(i)
		if (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c >= 192 and c < 0x2000:
			return true
	return false

## Görünen Label/Button düğümleri.
static func visible_controls(root: Node, out: Array[Control] = []) -> Array[Control]:
	for c in root.get_children():
		if c is CanvasItem and not (c as CanvasItem).visible:
			continue
		if (c is Label or c is Button) and _text_of(c) != "":
			out.append(c)
		visible_controls(c, out)
	return out

static func _text_of(c: Control) -> String:
	if c is Label:
		return (c as Label).text
	if c is Button:
		return (c as Button).text
	return ""

## İngilizce denetimi: görünen her metin kabul edilir olmalı.
func check_english(root: Node, label: String) -> int:
	var n := 0
	for c in visible_controls(root):
		var t := _text_of(c)
		var p := text_problem(t)
		check(p == "", "%s: '%s' (%s, %s)" % [label, t.c_escape(), p, c.name])
		n += 1
	return n

## Taşma: metin kontrol genişliğine sığar, kontrol görüntü ve en yakın kaydırma alanı içinde kalır.
func check_overflow(root: Node, vp: Vector2, label: String) -> void:
	var screen := Rect2(Vector2.ZERO, vp).grow(0.5)
	for c in visible_controls(root):
		if not c.is_visible_in_tree():
			continue
		var r := c.get_global_rect()
		var clip := _scroll_parent(c)
		if clip == null:
			check(screen.encloses(r), "%s: '%s' ekran dışına taşıyor %s (görüntü %s)" % [label, _text_of(c).c_escape(), r, vp])
		else:
			# Kaydırma alanında dikeyde dışarıda kalmak normal (kaydırılır); yatayda alan ve ekran içinde olmalı.
			check(r.position.x >= screen.position.x and r.end.x <= screen.end.x, "%s: '%s' ekran dışına taşıyor (yatay) %s" % [label, _text_of(c).c_escape(), r])
			var cr := clip.get_global_rect().grow(0.5)
			check(r.position.x >= cr.position.x and r.end.x <= cr.end.x, "%s: '%s' kaydırma alanından taşıyor %s > %s" % [label, _text_of(c).c_escape(), r, cr])
		var wraps := c is Label and (c as Label).autowrap_mode != TextServer.AUTOWRAP_OFF
		if not wraps:
			var w := _text_width(c)
			check(w <= c.size.x + 1.0, "%s: '%s' metni (%d px) kontrolden geniş (%d px)" % [label, _text_of(c).c_escape(), int(w), int(c.size.x)])

static func _scroll_parent(c: Node) -> ScrollContainer:
	var p := c.get_parent()
	while p != null:
		if p is ScrollContainer:
			return p
		p = p.get_parent()
	return null

static func _text_width(c: Control) -> float:
	var font := c.get_theme_font("font")
	var size := c.get_theme_font_size("font_size")
	var w := 0.0
	for line in _text_of(c).split("\n"):
		w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	if c is Button:
		var sb := c.get_theme_stylebox("normal")
		w += sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
	if c is Label and c.has_theme_stylebox("normal"):
		var lsb := c.get_theme_stylebox("normal")
		w += lsb.get_margin(SIDE_LEFT) + lsb.get_margin(SIDE_RIGHT)
	return w

func _viewport(size: Vector2i) -> SubViewport:
	var sv := SubViewport.new()
	sv.size = size
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	return sv

# --- Çıkarma betiği ---
func _test_extractor() -> void:
	var keys := Extract.ui_keys()
	var po := Extract.load_po(Extract.UI_PO)
	var cmp := Extract.compare(keys, po)
	check(keys.size() > 150, "arayüz anahtarları bulundu: %d" % keys.size())
	check(cmp.missing.is_empty(), "en_ui.po'da eksik anahtar yok: %s" % str(cmp.missing.slice(0, 10)))
	check(cmp.extra.is_empty(), "en_ui.po'da fazla anahtar yok: %s" % str(cmp.extra.slice(0, 10)))
	for k in ["Yeni Oyun", "Gün %d", "İnşa et: %s (%s)", "Odun", "Kullan", "Topla", "Sol alttaki çubuğu sürükleyerek yürü."]:
		check(keys.has(k), "çıkarılan anahtar: %s" % k)
	check(not keys.has("player") and not keys.has(""), "kimlikler/boş dizge anahtar değil")
	var ck := Extract.content_keys()
	check(ck.size() > 200, "içerik anahtarları bulundu: %d" % ck.size())
	check(ck.has("Yeni Şafak") and ck.has("Kapalı Kapılar"), "sonsöz başlıkları (varsayılan değerler) çıkarıldı")
	check(ck.has("Mühendislik Atölyesi") and ck.has("Telsiz"), "bina adı ve konuşan adı çıkarıldı")
	var content_cmp := Extract.compare_content(ck, Extract.load_po(Extract.CONTENT_PO))
	check(content_cmp.missing.is_empty() and content_cmp.extra.is_empty(), "içerik denetimi: eksik %s, fazla %s" % [content_cmp.missing, content_cmp.extra])
	var d: DialogueData = load("res://data/dialogues/bolum1_baslangic.tres")
	check(d != null and ck.has(String(d.lines[0].get("text", ""))), "diyalog satırı çıkarıldı")
	# .pot yazma ve .po okuma (kaçışlı ve çok satırlı)
	var tmp := "user://y1_test.pot"
	Extract.write_pot({"Satır \"bir\"\nİki": ["x:1"]}, tmp)
	var back := FileAccess.get_file_as_string(tmp)
	check(back.contains("msgid \"Satır \\\"bir\\\"\\nİki\""), ".pot kaçışları")
	DirAccess.remove_absolute(tmp)
	check(Extract.load_po(Extract.UI_PO).get("Bütün kayıtlar silinecek, elle alınan da.\nYeni oyun başlatılsın mı?", "") != "", ".po çok satırlı anahtar okunur")

# --- Menüler (İngilizce) ---
func _test_menus_english() -> void:
	_set_lang("en")
	check(tr("Yeni Oyun") == "New Game" and tr("Gün %d") % 3 == "Day 3", "İngilizce yüklü")
	for size in ASPECTS:
		var sv := _viewport(size)
		var mm := (load("res://scenes/ui/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
		sv.add_child(mm)
		await _frames(3)
		var label := "ana menü %s" % size
		check(mm.new_game_button().text == "New Game" and mm.settings_button().text == "Settings" and mm.quit_button().text == "Quit", "ana menü düğmeleri İngilizce")
		check_english(mm, label)
		check_overflow(mm, Vector2(size), label)
		mm.quit_button().pressed.emit()
		await _frames(2)
		check(mm.confirm_visible(), "çıkış onayı açık")
		check_english(mm, label + " onay")
		check_overflow(mm, Vector2(size), label + " onay")
		mm.cancel_confirm()
		var ss := mm.settings_screen()
		ss.open()
		await _frames(3)
		check_english(ss, "ayarlar %s" % size)
		check_overflow(ss, Vector2(size), "ayarlar %s" % size)
		check(ss.form().language_button("en").button_pressed and not ss.form().language_button("tr").button_pressed, "dil düğmesi İngilizce seçili")
		ss.close()
		sv.free()
	await _frames()

## Ayarlar ekranından dil değişimi: açık ekranlar anında yenilenir.
func _test_language_switch_menu() -> void:
	_set_lang("tr")
	var sv := _viewport(Vector2i(640, 360))
	var mm := (load("res://scenes/ui/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	sv.add_child(mm)
	await _frames(2)
	check(mm.new_game_button().text == "Yeni Oyun", "Türkçe başlar")
	var ss := mm.settings_screen()
	ss.open()
	await _frames()
	ss.form().language_button("en").pressed.emit()
	await _frames(2)
	check(Settings.language == "en" and TranslationServer.get_locale().begins_with("en"), "dil düğmesi dili değiştirir")
	check(ss.back_button().text == "Back" and ss.form().hint_reset_button().text == "Reset tips", "açık ayarlar ekranı yenilendi")
	check(mm.new_game_button().text == "New Game" and mm.continue_button().text == "Continue", "arkadaki ana menü yenilendi")
	check(ss.form().quality_button(0).text == "Low", "kalite düğmeleri yenilendi")
	check(FileAccess.file_exists(TEST_SETTINGS) and ConfigFile.new().load(TEST_SETTINGS) == OK, "dil ayarı kaydedildi")
	var cf := ConfigFile.new()
	cf.load(TEST_SETTINGS)
	check(String(cf.get_value("general", "language", "")) == "en", "kayıtta dil en")
	check_overflow(ss, Vector2(640, 360), "dil değişimi sonrası ayarlar")
	ss.form().language_button("tr").pressed.emit()
	await _frames(2)
	check(ss.back_button().text == "Geri" and mm.new_game_button().text == "Yeni Oyun", "Türkçeye geri döner")
	check(ss.form().language_button("tr").button_pressed, "Türkçe düğmesi seçili")
	sv.free()
	await _frames()

# --- Oyun ekranları ---
func _reset_world() -> void:
	get_tree().paused = false
	ResourceManager.reset()
	DayNightManager.reset()
	GameState.reset()
	JobBoard.reset()
	StoryState.reset()
	TechManager.reset()
	RegionManager.reset()

func _test_game_screens() -> void:
	_reset_world()
	_set_lang("en")
	for size in ASPECTS:
		await _game_screens_at(size)
	await _test_language_switch_game()
	_reset_world()

func _game_screens_at(size: Vector2i) -> void:
	_reset_world()
	var vp := Vector2(size)
	var sv := _viewport(size)
	var map: Node = (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	sv.add_child(map)
	await _frames(3)
	var ui := map.get_node("UI")
	var tag := " %s" % size
	# HUD (+ bildirimler, görev satırı) ve dokunmatik kontroller
	var hud: Hud = ui.get_node("Hud")
	hud.notify(tr("Yiyecek yetmedi: %d kişi aç kaldı") % 3)
	hud.notify(tr("Görev tamamlandı: %s") % "X")
	hud._on_resource_changed(Const.RES_WOOD, 0)
	await _frames()
	check(hud.day_text().begins_with("Day "), "HUD gün İngilizce: %s" % hud.day_text())
	check_english(hud, "HUD" + tag)
	check_overflow(hud, vp, "HUD" + tag)
	var touch: TouchControls = ui.get_node("TouchControls")
	check(touch.menu_button.label_text == "Menu", "menü düğmesi İngilizce")
	check_english(touch, "dokunmatik" + tag)
	# İstem: yakındaki bir inşa noktasının İngilizce istemi kontrol şeridine sığar
	var site := get_tree().get_first_node_in_group(Const.GROUP_BUILD_SITES)
	if site != null:
		touch.interact_button.set_target(site)
		await _frames()
		var pt := touch.interact_button.get_prompt_text()
		check(text_problem(pt) == "", "inşa istemi İngilizce: %s" % pt)
		check(touch.interact_button.label_text == "Use", "Kullan düğmesi İngilizce")
		touch.interact_button.set_target(null)
	# Yönetim: bütün sekmeler
	var menu: ManagementMenu = ui.get_node("ManagementMenu")
	menu.open()
	await _frames(2)
	check(menu.tab_button(ManagementMenu.TAB_UNITS).text == "Units", "sekme adı İngilizce")
	for t in ManagementMenu.TABS:
		if not menu.tab_button(t[0]).visible:
			continue
		menu.select_tab(t[0])
		await _frames(2)
		check_english(menu, "yönetim/%s%s" % [t[0], tag])
		check_overflow(menu, vp, "yönetim/%s%s" % [t[0], tag])
	menu.select_tab(ManagementMenu.TAB_QUESTS)
	menu.quest_page().select_sub(QuestPage.SUB_DOCS)
	await _frames(2)
	check_english(menu, "yönetim/belgeler" + tag)
	check_overflow(menu, vp, "yönetim/belgeler" + tag)
	menu.quest_page().select_sub(QuestPage.SUB_QUESTS)
	menu.close()
	# Duraklatma + içindeki ayarlar
	var pause: PauseMenu = ui.get_node("PauseMenu")
	pause.open()
	await _frames(2)
	check(pause.main_menu_button().text == "Save & Main Menu", "duraklatma İngilizce")
	check_english(pause, "duraklatma" + tag)
	check_overflow(pause, vp, "duraklatma" + tag)
	pause.settings_screen().open()
	await _frames(2)
	check_english(pause.settings_screen(), "duraklatma/ayarlar" + tag)
	check_overflow(pause.settings_screen(), vp, "duraklatma/ayarlar" + tag)
	pause.close()
	# Araç menüsü
	var vehicle := get_tree().get_first_node_in_group(&"vehicle") as Vehicle
	var vm: VehicleMenu = ui.get_node("VehicleMenu")
	if vehicle != null:
		vm.open(vehicle)
		await _frames(2)
		check_english(vm, "araç" + tag)
		check_overflow(vm, vp, "araç" + tag)
		vm.close()
	# Diyalog kutusu (gerçek veri + seçenekli diyalog)
	var box: DialogueBox = ui.get_node("DialogueBox")
	for path in ["res://data/dialogues/bolum1_baslangic.tres", "res://data/dialogues/karar1.tres"]:
		var d: DialogueData = load(path)
		EventBus.dialogue_requested.emit(d)
		await _frames(2)
		var guard := 0
		while box.is_showing() and box.choice_count() == 0 and guard < 30:
			check_english(box, "diyalog" + tag)
			check_overflow(box, vp, "diyalog" + tag)
			box.advance()
			guard += 1
			await _frames()
		if box.choice_count() > 0:
			check_english(box, "diyalog seçenekleri" + tag)
			check_overflow(box, vp, "diyalog seçenekleri" + tag)
		box.abort()
		await _frames()
	get_tree().paused = false
	# Final ekranı
	var ending: EndingScreen = ui.get_node("EndingScreen")
	ending.fade_time = 0.0
	var sd := get_tree().get_first_node_in_group(&"story_director")
	var title := "Yeni Şafak"
	var epi := ""
	if sd != null:
		title = sd.ending_title(&"yeni_safak")
		epi = sd.epilogue_text(&"yeni_safak")
	ending.show_ending(&"yeni_safak", title, epi)
	await _frames(2)
	check(ending.new_game_button().text == "New Game" and ending.continue_button().text == "Keep Playing", "final düğmeleri İngilizce")
	check(ending.stats_label_text().begins_with("Day "), "final istatistiği İngilizce")
	check_english(ending, "final" + tag)
	check_overflow(ending, vp, "final" + tag)
	ending.continue_playing()
	# Game Over
	var over: GameOverScreen = ui.get_node("GameOver")
	over.show_stats({"day": 4, "rescued": 3, "zombies_killed": 25, "play_time_sec": 600.0, "resources": {Const.RES_WOOD: 10}})
	await _frames(2)
	check(over.restart_button().text == "Restart" and over.row_text("day") == "Day reached: 4", "Game Over İngilizce")
	check_english(over, "game over" + tag)
	check_overflow(over, vp, "game over" + tag)
	get_tree().paused = false
	sv.free()
	await _frames(2)

## Oyun içinde dil değişimi: HUD ve (açık) yönetim ekranı anında yenilenir.
func _test_language_switch_game() -> void:
	_reset_world()
	_set_lang("tr")
	var sv := _viewport(Vector2i(640, 360))
	var map: Node = (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	sv.add_child(map)
	await _frames(3)
	var hud: Hud = map.get_node("UI/Hud")
	var menu: ManagementMenu = map.get_node("UI/ManagementMenu")
	var touch: TouchControls = map.get_node("UI/TouchControls")
	check(hud.day_text() == "Gün 1", "HUD Türkçe başlar")
	menu.open()
	await _frames()
	_set_lang("en")
	await _frames(2)
	check(hud.day_text() == "Day 1", "HUD dil değişiminde yenilendi: %s" % hud.day_text())
	check(menu.time_line().begins_with("Day 1") and menu.time_line().contains("Region: "), "gün ve bölge satırı yenilendi: %s" % menu.time_line())
	check(menu.tab_button(ManagementMenu.TAB_UNITS).text == "Units" and menu.close_button().text == "Close", "açık yönetim ekranı yenilendi")
	check(menu.resource_line(Const.RES_WOOD).begins_with("Wood: "), "kaynak satırı yenilendi: %s" % menu.resource_line(Const.RES_WOOD))
	check(touch.menu_button.label_text == "Menu", "dokunmatik menü düğmesi yenilendi")
	check(menu.swap_button_count() == 0 or menu.swap_button(0).text.contains("Worker"), "dönüşüm düğmesi yenilendi")
	_set_lang("tr")
	await _frames(2)
	check(hud.day_text() == "Gün 1" and menu.tab_button(ManagementMenu.TAB_UNITS).text == "Birlikler", "Türkçeye geri döner")
	menu.close()
	sv.free()
	await _frames(2)

# --- Türkçe görünüm ---
func _test_turkish_unchanged() -> void:
	_reset_world()
	_set_lang("tr")
	var sv := _viewport(Vector2i(640, 360))
	var mm := (load("res://scenes/ui/menu/main_menu.tscn") as PackedScene).instantiate() as MainMenu
	sv.add_child(mm)
	await _frames(2)
	check(mm.new_game_button().text == "Yeni Oyun" and mm.settings_button().text == "Ayarlar" and mm.quit_button().text == "Çıkış", "Türkçe ana menü aynı")
	var ss := mm.settings_screen()
	check(ss.back_button().text == "Geri" and ss.form().quality_button(2).text == "Yüksek" and ss.form().hint_reset_button().text == "İpuçlarını sıfırla", "Türkçe ayarlar aynı")
	check(ss.form().language_button("tr").text == "Türkçe" and ss.form().language_button("en").text == "English", "dil adları kendi dilinde")
	sv.free()
	var sv2 := _viewport(Vector2i(640, 360))
	var map: Node = (load("res://scenes/world/test_map.tscn") as PackedScene).instantiate()
	sv2.add_child(map)
	await _frames(3)
	var hud: Hud = map.get_node("UI/Hud")
	check(hud.day_text() == "Gün 1", "Türkçe HUD aynı")
	check(hud.resource_text(Const.RES_WOOD).begins_with("Odun "), "Türkçe kaynak adı aynı")
	var menu: ManagementMenu = map.get_node("UI/ManagementMenu")
	menu.open()
	await _frames()
	check(menu.tab_button(ManagementMenu.TAB_SETTINGS).text == "Ayarlar ve Kayıt" and menu.save_button().text == "Kaydet", "Türkçe yönetim aynı")
	check(menu.resource_line(Const.RES_WOOD).begins_with("Odun: "), "Türkçe kaynak satırı aynı")
	var site := get_tree().get_first_node_in_group(Const.GROUP_BUILD_SITES)
	if site != null and site.has_method("get_prompt"):
		var p: String = site.get_prompt()
		check(p.contains("İnşa et") or p.contains("eksik") or p.contains("gerekli") or p.contains("kilitli") or p.contains("Sv.") or p.contains("Karargâh"), "Türkçe istem aynı: %s" % p)
	menu.close()
	sv2.free()
	await _frames(2)

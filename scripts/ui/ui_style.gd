class_name UiStyle
extends RefCounted
## E. Arayüz: ortak renkler (ART-BIBLE paleti), yazı boyutları, tema ve yardımcılar.

## Dünyanın renk ailesinden (`tools/art/ortam/ortam_cizim.py` AILE): koyu toprak, ahşap kahvesi, kemik ve kehribar.
const INK := Color("120d0b")
const NIGHT_SHADOW := Color("1e1613")
const DUSK_SHADOW := Color("2f231d")
const STONE_DARK := Color("4a382d")
const STONE_MID := Color("7a6151")
const STONE_LIGHT := Color("a8947f")
const BONE := Color("cfc0a8")
const PAPER := Color("f2e8d2")
const LAMP := Color("eebc4e")
const MOON := Color("c9cdbb")
const GOOD := Color("6fbf73")
const WARN := Color("e8b84a")
const BAD := Color("d6453d")
## Kötü haberin yazısı: gündüz göğünün önündeki koyu hapta `BAD` okunmaz.
const BAD_TEXT := Color("f58a7c")

## 640x360 görüntüde okunur en küçük yazı; başlıklar bir adım büyük.
const FONT_SIZE := 10
const TITLE_FONT_SIZE := 14
## Dokunmatik dostu en küçük düğme yüksekliği (sanal piksel).
const MIN_BUTTON_HEIGHT := 32.0

## Kaynak adları ve renkleri (MVP'de yalnızca odun ve metal gösterilir; diğerleri hazır).
const RESOURCE_NAMES := {
	Const.RES_WOOD: "Odun",  # i18n
	Const.RES_METAL: "Metal",  # i18n
	Const.RES_FOOD: "Yiyecek",  # i18n
	Const.RES_AMMO: "Mühimmat",  # i18n
	Const.RES_MEDICINE: "İlaç",  # i18n
	Const.RES_FUEL: "Yakıt",  # i18n
}
const RESOURCE_COLORS := {
	Const.RES_WOOD: Color("c9a46a"),
	Const.RES_METAL: Color("7f93a0"),
	Const.RES_FOOD: Color("b9cf7a"),
	Const.RES_AMMO: Color("e8923a"),
	Const.RES_MEDICINE: Color("f2ead8"),
	Const.RES_FUEL: Color("e8742a"),
}
const ROLE_NAMES := {
	Const.ROLE_WORKER: "İşçi",  # i18n
	Const.ROLE_SOLDIER: "Asker",  # i18n
	Const.ROLE_DOCTOR: "Doktor",  # i18n
	Const.ROLE_ENGINEER: "Mühendis",  # i18n
}

static func resource_name(type: StringName) -> String:
	return tx(RESOURCE_NAMES.get(type, String(type)))

static func resource_color(type: StringName) -> Color:
	return RESOURCE_COLORS.get(type, BONE)

static func role_name(role: StringName) -> String:
	return tx(ROLE_NAMES.get(role, String(role)))

## B1: birliğin arayüz adı: "Asker 2" (rolündeki katılım sırası, 1'den). Yönetici yoksa yalnız rol adı.
static func unit_label(unit: Node) -> String:
	if unit == null or not is_instance_valid(unit):
		return tx("Birlik")
	var role = unit.get("role")
	if not role is StringName:
		return tx("Birlik")
	var um = unit.get("manager")
	if um == null and unit.is_inside_tree():
		um = unit.get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um != null and is_instance_valid(um) and um.has_method("get_units"):
		var idx: int = (um.get_units(role) as Array).find(unit)
		if idx >= 0:
			return tx("%s %d") % [role_name(role), idx + 1]
	return role_name(role)

# --- Yerelleştirme (Y1) ---
## Düğüm dışı/statik bağlamda `tr()` karşılığı: metni etkin dile çevirir (anahtar Türkçe kaynak metin).
static func tx(text: String) -> String:
	if text == "":
		return ""
	return String(TranslationServer.translate(text))

## Çevrilecek anahtarı denetime yazar ve metni etkin dilde gösterir. Dil değişince `retranslate()` aynı
## anahtardan yeniden çevirir (sabit başlık/düğme metinleri için).
static func set_key(c: Control, key: String) -> void:
	c.set_meta(&"tr_key", key)
	if c is Label:
		(c as Label).text = tx(key)
	elif c is Button:
		(c as Button).text = tx(key)

## Sabit metinli etiket: `make_label(tr(key))` gibi, ama dil değişiminde kendini yeniler.
static func label_t(key: String, color := PAPER, size := FONT_SIZE) -> Label:
	var l := make_label("", color, size)
	set_key(l, key)
	return l

## Sabit metinli düğme: dil değişiminde kendini yeniler.
static func button_t(key: String, min_width := 0.0) -> Button:
	var b := make_button("", min_width)
	set_key(b, key)
	return b

## `root` altındaki anahtarlı (label_t/button_t/set_key) bütün denetimleri etkin dile çevirir.
static func retranslate(root: Node) -> void:
	if root is Control and root.has_meta(&"tr_key"):
		set_key(root as Control, String(root.get_meta(&"tr_key")))
	if root is Control and root.has_meta(&"tr_tip"):
		(root as Control).tooltip_text = tx(String(root.get_meta(&"tr_tip")))
	for c in root.get_children():
		retranslate(c)

## Güvenli alan boşlukları (sol, üst, sağ, alt) görüntü biriminde. A'nın yardımcısını yeniden kullanır.
static func safe_insets(vp: Vector2) -> Vector4:
	var screen := DisplayServer.window_get_current_screen()
	return TouchControls.compute_insets(DisplayServer.get_display_safe_area(), DisplayServer.screen_get_position(screen),
			DisplayServer.screen_get_size(screen), vp, DisplayServer.window_get_size())

## 0..24 saati "SS:DD" yapar.
static func format_clock(hours: float) -> String:
	var total_min := int(floor(hours * 60.0)) % (24 * 60)
	return "%02d:%02d" % [total_min / 60, total_min % 60]

## Saniyeyi "dk:sn" yapar.
static func format_duration(sec: float) -> String:
	var s := maxi(int(sec), 0)
	return "%02d:%02d" % [s / 60, s % 60]

static func flat_box(bg: Color, border: Color = INK, border_w := 1, pad := 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_content_margin_all(pad)
	return sb

const FRAME_PATH := "res://assets/ui/panel_frame.png"
## Çerçeve dokusunun 9 dilim kenarı (24x24 doku, köşe 8 px).
const FRAME_MARGIN := 8

## X1: Pixelbolt panel çerçevesi (perçinli koyu taş; ayarlar, duraklatma, yönetim, onay pencereleri).
## Doku yoksa eşdeğer düz kutu. `pad`: iç boşluk (en az çerçeve kalınlığı kadar okunur kalır).
static func frame_box(pad := 8) -> StyleBox:
	var tex: Texture2D = load(FRAME_PATH) if ResourceLoader.exists(FRAME_PATH) else null
	if tex == null:
		return flat_box(DUSK_SHADOW, INK, 1, pad)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = FRAME_MARGIN
	sb.texture_margin_top = FRAME_MARGIN
	sb.texture_margin_right = FRAME_MARGIN
	sb.texture_margin_bottom = FRAME_MARGIN
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.set_content_margin_all(maxf(pad, 4.0))
	return sb

static var _knob: ImageTexture

## Kaydırıcı tutamağı: 10x16, koyu kenarlı kemik rengi (düğmelerle aynı köşeli dil).
static func _slider_knob() -> ImageTexture:
	if _knob == null:
		var img := Image.create(10, 16, false, Image.FORMAT_RGBA8)
		img.fill(INK)
		img.fill_rect(Rect2i(1, 1, 8, 14), STONE_LIGHT)
		img.fill_rect(Rect2i(1, 1, 8, 1), BONE)
		img.fill_rect(Rect2i(1, 14, 8, 1), STONE_MID)
		_knob = ImageTexture.create_from_image(img)
	return _knob

static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = FONT_SIZE
	t.set_font_size("font_size", "Label", FONT_SIZE)
	t.set_color("font_color", "Label", PAPER)
	t.set_font_size("font_size", "Button", FONT_SIZE)
	t.set_color("font_color", "Button", PAPER)
	t.set_color("font_hover_color", "Button", PAPER)
	t.set_color("font_pressed_color", "Button", LAMP)
	t.set_color("font_disabled_color", "Button", STONE_MID)
	t.set_stylebox("normal", "Button", flat_box(STONE_DARK, INK, 1, 6))
	t.set_stylebox("hover", "Button", flat_box(STONE_MID, INK, 1, 6))
	t.set_stylebox("pressed", "Button", flat_box(DUSK_SHADOW, LAMP, 1, 6))
	t.set_stylebox("disabled", "Button", flat_box(NIGHT_SHADOW, INK, 1, 6))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for k: Array in [["grabber", STONE_DARK], ["grabber_highlight", STONE_MID], ["grabber_pressed", STONE_MID]]:
		t.set_stylebox(k[0], "VScrollBar", flat_box(k[1], INK, 1, 3))
	t.set_stylebox("slider", "HSlider", flat_box(NIGHT_SHADOW, INK, 1, 3))
	for k: String in ["grabber_area", "grabber_area_highlight"]:
		t.set_stylebox(k, "HSlider", flat_box(STONE_MID, INK, 1, 3))
	for k: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(k, "HSlider", _slider_knob())
	t.set_stylebox("scroll", "VScrollBar", flat_box(NIGHT_SHADOW, INK, 0, 4))
	t.set_stylebox("panel", "PanelContainer", flat_box(Color(DUSK_SHADOW, 0.94), STONE_DARK, 1, 6))
	return t

static func make_label(text := "", color := PAPER, size := FONT_SIZE) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func make_button(text: String, min_width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, MIN_BUTTON_HEIGHT)
	b.focus_mode = Control.FOCUS_NONE
	return b

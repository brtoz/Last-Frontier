class_name UiStyle
extends RefCounted
## E. Arayüz: ortak renkler (ART-BIBLE paleti), yazı boyutları, tema ve yardımcılar.

const INK := Color("0d0b14")
const NIGHT_SHADOW := Color("1a1626")
const DUSK_SHADOW := Color("2b2438")
const STONE_DARK := Color("433a52")
const STONE_MID := Color("6a5f72")
const STONE_LIGHT := Color("9a8f95")
const BONE := Color("cfc4b8")
const PAPER := Color("f2ead8")
const LAMP := Color("f5c542")
const MOON := Color("c8d8f0")
const GOOD := Color("6fbf73")
const WARN := Color("e8b84a")
const BAD := Color("d6453d")

## 640x360 görüntüde okunur en küçük yazı; başlıklar bir adım büyük.
const FONT_SIZE := 10
const TITLE_FONT_SIZE := 14
## Dokunmatik dostu en küçük düğme yüksekliği (sanal piksel).
const MIN_BUTTON_HEIGHT := 32.0

## Kaynak adları ve renkleri (MVP'de yalnızca odun ve metal gösterilir; diğerleri hazır).
const RESOURCE_NAMES := {
	Const.RES_WOOD: "Odun",
	Const.RES_METAL: "Metal",
	Const.RES_FOOD: "Yiyecek",
	Const.RES_AMMO: "Mühimmat",
	Const.RES_MEDICINE: "İlaç",
	Const.RES_FUEL: "Yakıt",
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
	Const.ROLE_WORKER: "İşçi",
	Const.ROLE_SOLDIER: "Asker",
	Const.ROLE_DOCTOR: "Doktor",
	Const.ROLE_ENGINEER: "Mühendis",
}

static func resource_name(type: StringName) -> String:
	return RESOURCE_NAMES.get(type, String(type))

static func resource_color(type: StringName) -> Color:
	return RESOURCE_COLORS.get(type, BONE)

static func role_name(role: StringName) -> String:
	return ROLE_NAMES.get(role, String(role))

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
	t.set_stylebox("panel", "PanelContainer", flat_box(Color(DUSK_SHADOW, 0.92), INK, 1, 6))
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

class_name UiIcons
extends RefCounted
## X1: arayüz ikonları (16x16, Pixelbolt; `assets/ui/icon_*.png`). Kaynak, rol, bina ve durum ikonlarını
## adla bulur, önbellekte tutar ve tam sayı ölçekli `TextureRect` / maliyet satırı kurar.
## Dosya yoksa null döner; çağıranlar ikonsuz (yalnız metin) devam eder.

const DIR := "res://assets/ui/"
const SIZE := 16

## Kaynak türü → ikon adı.
const RESOURCE_ICONS := {
	Const.RES_WOOD: &"wood",
	Const.RES_METAL: &"metal",
	Const.RES_FOOD: &"food",
	Const.RES_AMMO: &"ammo",
	Const.RES_MEDICINE: &"medicine",
	Const.RES_FUEL: &"fuel",
}
const ROLE_ICONS := {
	Const.ROLE_WORKER: &"role_worker",
	Const.ROLE_SOLDIER: &"role_soldier",
	Const.ROLE_DOCTOR: &"role_doctor",
	Const.ROLE_ENGINEER: &"role_engineer",
}
## Bina ikonu yoksa kullanılan genel ikon (inşa noktası).
const BUILDING_FALLBACK := &"bld_site"

static var _cache: Dictionary = {}

## `assets/ui/icon_<name>.png`; yoksa null.
static func icon(name: StringName) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var path := "%sicon_%s.png" % [DIR, name]
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[name] = tex
	return tex

static func resource_icon(type: StringName) -> Texture2D:
	return icon(RESOURCE_ICONS.get(type, &"")) if RESOURCE_ICONS.has(type) else null

static func role_icon(role: StringName) -> Texture2D:
	return icon(ROLE_ICONS.get(role, &"")) if ROLE_ICONS.has(role) else null

## `icon_bld_<id>.png`; bilinmeyen bina için genel inşa noktası ikonu.
static func building_icon(id: StringName) -> Texture2D:
	var t := icon(StringName("bld_%s" % id)) if id != &"" else null
	return t if t != null else icon(BUILDING_FALLBACK)

## Tam sayı ölçekli (1x = 16 px, 2x = 32 px) ikon düğümü. `tex` null ise boş ama yer kaplayan düğüm.
static func make_icon(tex: Texture2D, scale := 1) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var s := float(SIZE * maxi(scale, 1))
	r.custom_minimum_size = Vector2(s, s)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

## Maliyet/ödül satırı: her kaynak için [ikon][miktar]. `missing` içindeki türler BAD renkte.
## Boş sözlükte `empty_text` yazılır. `prefix` verilirse en başa etiket konur ("Maliyet:").
static func cost_box(cost: Dictionary, prefix := "", missing: Dictionary = {}, empty_text := "yok", color := UiStyle.PAPER) -> HBoxContainer:  # i18n
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	box.name = "CostBox"
	if prefix != "":
		box.add_child(UiStyle.make_label(prefix, UiStyle.STONE_LIGHT))
	if cost.is_empty():
		box.add_child(UiStyle.make_label(UiStyle.tx(empty_text), color))
		return box
	var first := true
	for type in cost:
		var t := StringName(type)
		if not first:
			box.add_child(_gap(4))
		first = false
		var tex := resource_icon(t)
		if tex != null:
			var ic := make_icon(tex)
			ic.tooltip_text = UiStyle.resource_name(t)
			box.add_child(ic)
			box.add_child(UiStyle.make_label(str(int(cost[type])), UiStyle.BAD if missing.has(type) else color))
		else:
			box.add_child(UiStyle.make_label("%d %s" % [int(cost[type]), UiStyle.resource_name(t)], color))
	return box

## Bir kutudaki ikonların sayısı (testler için; iç içe kutuları da sayar).
static func count_icons(node: Node) -> int:
	var n := 0
	for c in node.get_children():
		if c is TextureRect and (c as TextureRect).texture != null:
			n += 1
		n += count_icons(c)
	return n

static func _gap(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

extends Node
## V3 (varlık: arka planlar ve efektler) testi. Çalıştır: tools/test.sh
## Parallax: 9 bölge × 3 katman PNG; boyut, alfa yalnızca 0/255, alt satır zemin (dolu), dikiş.
## Efektler: SpriteFrames yükleniyor, "default" animasyonu, kare sayısı/FPS/döngü, kare boyutu,
## alfa 0/255, boş kare yok, zemine oturan efektlerde son satır dolu. Bütçe: doku ≤ 1024.
## UI ikonları: 16x16, alfa 0/255.

var failures := 0

const REGIONS: Array[String] = ["orman", "baslangic", "kasaba", "askeri", "yeralti", "hastane", "sanayi", "sehir", "siginak"]
const LAYER_SIZES := {1: Vector2i(768, 240), 2: Vector2i(768, 216), 3: Vector2i(768, 192)}
## Dikiş: ilk ve son sütunun siluet yüksekliği en çok bu kadar farklı olabilir (komşu sütun gibi).
const SEAM_MAX_TOP_DIFF := 18  # 1,5 kat ölçek (eski sınır 12)
## Dikiş: ilk ve son sütunda alfası farklı satırların payı en çok bu oran.
const SEAM_MAX_MISMATCH := 0.25

## id: [kare boyutu, kare sayısı, fps, döngü, son satır dolu olmalı mı]
const EFFECTS := {
	"campfire": [Vector2i(24, 36), 4, 6.0, true, true],
	"lamp_flame": [Vector2i(24, 36), 4, 6.0, true, true],
	"build_sparkle": [Vector2i(72, 72), 4, 10.0, false, false],
	"dust": [Vector2i(72, 72), 6, 12.0, false, true],
	"hit_spark": [Vector2i(24, 24), 3, 16.0, false, false],
	"spit": [Vector2i(24, 24), 4, 12.0, false, false],
	"muzzle_flash": [Vector2i(24, 24), 3, 24.0, false, false],
	"explosion": [Vector2i(72, 72), 8, 16.0, false, false],
	"blood_zombie": [Vector2i(24, 24), 4, 14.0, false, false],
	"blood_human": [Vector2i(24, 24), 4, 14.0, false, false],
}

const ICONS: Array[String] = ["wood", "metal", "food", "ammo", "medicine", "fuel", "health", "day", "night", "build", "upgrade"]

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	for id in REGIONS:
		for n in LAYER_SIZES:
			_check_layer(id, n)
	for id in EFFECTS:
		_check_effect(id, EFFECTS[id])
	for n in ICONS:
		_check_icon(n)
	return failures

func _check_icon(n: String) -> void:
	var path := "res://assets/ui/icon_%s.png" % n
	var img := _load_image(path)
	check(img != null, "%s yüklenmeli" % path)
	if img == null:
		return
	check(img.get_size() == Vector2i(16, 16), "%s 16x16 olmalı" % path)
	check(_partial_alpha_count(img, Rect2i(Vector2i.ZERO, img.get_size())) == 0, "%s yarı saydam piksel içermemeli" % path)
	check(_opaque_count(img, Rect2i(Vector2i.ZERO, img.get_size())) > 0, "%s boş olmamalı" % path)

## Yalnızca 0 ve 255 alfa; yarı saydam piksel sayısı.
static func _partial_alpha_count(img: Image, rect: Rect2i) -> int:
	var c := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var a := img.get_pixel(x, y).a8
			if a != 0 and a != 255:
				c += 1
	return c

static func _opaque_count(img: Image, rect: Rect2i) -> int:
	var c := 0
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			if img.get_pixel(x, y).a8 == 255:
				c += 1
	return c

## Sütundaki en üst dolu satır (yoksa yükseklik).
static func _column_top(img: Image, x: int) -> int:
	for y in img.get_height():
		if img.get_pixel(x, y).a8 == 255:
			return y
	return img.get_height()

func _load_image(path: String) -> Image:
	if not ResourceLoader.exists(path):
		return null
	var tex := load(path) as Texture2D
	return tex.get_image() if tex else null

func _check_layer(id: String, n: int) -> void:
	var path := "res://assets/environment/%s/layer_%d.png" % [id, n]
	var img := _load_image(path)
	check(img != null, "%s yüklenmeli" % path)
	if img == null:
		return
	var size: Vector2i = LAYER_SIZES[n]
	check(img.get_size() == size, "%s boyutu %s olmalı (bulunan %s)" % [path, size, img.get_size()])
	if img.get_size() != size:
		return
	var w := size.x
	var h := size.y
	check(_partial_alpha_count(img, Rect2i(0, 0, w, h)) == 0, "%s yarı saydam piksel içermemeli" % path)
	check(_opaque_count(img, Rect2i(0, h - 1, w, 1)) == w, "%s alt satırı (zemin) tamamen dolu olmalı" % path)
	check(_opaque_count(img, Rect2i(0, 0, w, 1)) < w, "%s üst satırı şeffaf kalmalı (gökyüzü görünsün)" % path)
	# Dikiş: 511. sütun 0. sütunun komşusu olarak tekrar eder.
	var top_diff := absi(_column_top(img, 0) - _column_top(img, w - 1))
	check(top_diff <= SEAM_MAX_TOP_DIFF, "%s dikiş: ilk/son sütun siluet farkı %d px" % [path, top_diff])
	var mismatch := 0
	for y in h:
		if (img.get_pixel(0, y).a8 == 255) != (img.get_pixel(w - 1, y).a8 == 255):
			mismatch += 1
	check(float(mismatch) / h <= SEAM_MAX_MISMATCH, "%s dikiş: ilk/son sütunda %d satır uyuşmuyor" % [path, mismatch])

func _check_effect(id: String, spec: Array) -> void:
	var path := "res://assets/effects/%s/%s_frames.tres" % [id, id]
	check(ResourceLoader.exists(path), "%s bulunmalı" % path)
	if not ResourceLoader.exists(path):
		return
	var sf := load(path) as SpriteFrames
	check(sf != null, "%s SpriteFrames olmalı" % path)
	if sf == null:
		return
	var size: Vector2i = spec[0]
	var count: int = spec[1]
	check(sf.get_animation_names().size() == 1 and sf.has_animation(&"default"), "%s tek animasyon 'default' olmalı" % id)
	if not sf.has_animation(&"default"):
		return
	check(sf.get_frame_count(&"default") == count, "%s kare sayısı %d olmalı (bulunan %d)" % [id, count, sf.get_frame_count(&"default")])
	check(is_equal_approx(sf.get_animation_speed(&"default"), spec[2]), "%s FPS %s olmalı" % [id, spec[2]])
	check(sf.get_animation_loop(&"default") == spec[3], "%s döngü %s olmalı" % [id, spec[3]])
	var png := "res://assets/effects/%s/%s.png" % [id, id]
	var sheet := _load_image(png)
	check(sheet != null, "%s yüklenmeli" % png)
	if sheet == null:
		return
	check(sheet.get_width() <= 1024 and sheet.get_height() <= 1024, "%s doku ≤ 1024 (Art Bible 9)" % png)
	var any_bottom := false
	for i in sf.get_frame_count(&"default"):
		var at := sf.get_frame_texture(&"default", i) as AtlasTexture
		check(at != null, "%s kare %d AtlasTexture olmalı" % [id, i])
		if at == null:
			continue
		check(at.atlas.resource_path == png, "%s kare %d doku yolu %s olmalı" % [id, i, png])
		check(Vector2i(at.region.size) == size, "%s kare %d boyutu %s olmalı" % [id, i, size])
		check(sf.get_frame_duration(&"default", i) == 1.0, "%s kare %d süresi 1.0 olmalı" % [id, i])
		var r := Rect2i(at.region)
		check(_partial_alpha_count(sheet, r) == 0, "%s kare %d yarı saydam piksel içermemeli" % [id, i])
		check(_opaque_count(sheet, r) > 0, "%s kare %d boş olmamalı" % [id, i])
		if _opaque_count(sheet, Rect2i(r.position.x, r.end.y - 1, r.size.x, 1)) > 0:
			any_bottom = true
	if spec[4]:
		check(any_bottom, "%s zemine oturmalı (son satırda dolu piksel)" % id)

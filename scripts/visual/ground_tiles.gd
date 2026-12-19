class_name GroundTiles
extends Node2D
## Zemin karoları (X2): V2'nin `assets/environment/ground/ground_*.png` (16x16) karoları haritanın
## düz zemin çiziminin (`Ground/Visual`, ColorRect) yerine. Üst sıra çimli `top_a/b/c` karolarından,
## tohumlu desenle bir kez kurulan 256 px'lik şerit; altı `fill` karosu. İkisi de doku tekrarıyla
## (`TEXTURE_REPEAT_ENABLED`) tek dikdörtgen olarak çizilir: iki çizim komutu, yeniden çizim yok,
## kaliteden bağımsız. Karolar 16 px ızgarasına hizalı, dikişsiz. Karo yoksa yer tutucu kalır.

const TILE := 16
const VARIANTS: Array[String] = ["top_a", "top_b", "top_c"]
## Üst şeridin karo sayısı (tekrar uzunluğu 16 karo = 256 px).
const STRIP_TILES := 16
## Dolgu bloğu (karo): tek dolgu karosunun rastgele yatay/dikey aynalarından kurulur, taş deseninin
## 16 px'lik ızgarası göze batmasın. Aynalanmış karo kendi kenarıyla buluşur: dikiş yok.
const FILL_COLS := 8
const FILL_ROWS := 4

@export_dir var tile_dir := "res://assets/environment/ground"
## Çizilecek x aralığı (16'ya yuvarlanır) ve zemin derinliği.
@export var x_from := -10704.0
@export var x_to := 14704.0
@export var depth := 240.0
## Karolar yüklenince gizlenecek yer tutucu.
@export var placeholder_path: NodePath = ^"../Visual"
@export var seed_value := 7

var top_strip: Texture2D
var fill: Texture2D

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if not load_tiles():
		visible = false
		return
	var ph := get_node_or_null(placeholder_path) as CanvasItem
	if ph:
		ph.visible = false
	queue_redraw()

## Karoları yükler; hepsi varsa true.
func load_tiles() -> bool:
	var tops: Array[Image] = []
	for v in VARIANTS:
		var t := _load(v)
		if t == null:
			return false
		tops.append(t.get_image())
	var fill_tex := _load("fill")
	if fill_tex == null:
		return false
	var strip := Image.create(TILE * STRIP_TILES, TILE, false, tops[0].get_format())
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in STRIP_TILES:
		# Çoğu karo düz çim (a), arada b/c çeşitleri.
		var r := rng.randf()
		var img := tops[0] if r < 0.55 else (tops[1] if r < 0.8 else tops[2])
		if img.get_format() != strip.get_format():
			img.convert(strip.get_format())
		strip.blit_rect(img, Rect2i(0, 0, TILE, TILE), Vector2i(i * TILE, 0))
	top_strip = ImageTexture.create_from_image(strip)
	var f := fill_tex.get_image()
	var block := Image.create(TILE * FILL_COLS, TILE * FILL_ROWS, false, f.get_format())
	for y in FILL_ROWS:
		for x in FILL_COLS:
			var t := f.duplicate() as Image
			if rng.randf() < 0.5:
				t.flip_x()
			if rng.randf() < 0.5:
				t.flip_y()
			block.blit_rect(t, Rect2i(0, 0, TILE, TILE), Vector2i(x * TILE, y * TILE))
	fill = ImageTexture.create_from_image(block)
	return true

func _load(variant: String) -> Texture2D:
	var path := tile_dir.path_join("ground_%s.png" % variant)
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

func has_tiles() -> bool:
	return top_strip != null and fill != null

func _draw() -> void:
	if not has_tiles():
		return
	var x0 := floorf(x_from / TILE) * TILE
	var w := ceilf((x_to - x0) / TILE) * TILE
	draw_texture_rect(top_strip, Rect2(x0, 0.0, w, TILE), true)
	draw_texture_rect(fill, Rect2(x0, TILE, w, maxf(depth - TILE, 0.0)), true)

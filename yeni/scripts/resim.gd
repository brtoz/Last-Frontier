class_name Resim
## Yan yana kareli şeritlerden animasyon ve basamaklı ışık dokusu üretir; sonuçlar saklanır.

const LIDER := {idle = [4, 5, true], walk = [6, 10, true], run = [6, 14, true], interact = [4, 8, false], injured = [2, 6, false], death = [6, 10, false]}
const KOYLU := {idle = [4, 5, true], walk = [6, 10, true], work = [6, 8, true], injured = [2, 6, false], sit = [2, 2, true], el = EL}
const CEKICLI := {idle = [4, 5, true], walk = [6, 10, true], work = [6, 8, true], injured = [2, 6, false], el = EL}
const SILAHLI := {idle = [4, 5, true], walk = [6, 10, true], attack = [6, 12, false], injured = [2, 6, false], el = EL}
const ECE := {idle = [4, 5, true], walk = [6, 10, true], point = [4, 6, false], sit = [2, 2, true]}
const LEYLA := {idle = [4, 5, true], walk = [6, 10, true], point = [4, 6, false], sit = [2, 2, true], work = [6, 5, true]}
const TUKUREN := {idle = [4, 5, true], walk = [6, 7, true], hazir = [4, 4, false], attack = [6, 10, false], hit = [2, 10, false], death = [6, 10, false]}
const KEMAL := {idle = [4, 5, true], walk = [6, 10, true], work = [6, 8, true], point = [4, 6, false], sit = [2, 2, true]}
const SELIM := {idle = [4, 5, true], walk = [6, 10, true], point = [4, 6, false], sit = [2, 2, true]}
const IRI := {idle = [4, 4, true], walk = [6, 5, true], idle_goz = [4, 4, true], walk_goz = [6, 4, true], attack = [8, 12, false], hit = [2, 10, false], death = [8, 9, false]}
const DENEK := {idle = [4, 4, true], walk = [6, 5, true], attack = [8, 12, false], hit = [2, 10, false], death = [8, 6, false], cekil = [6, 4, true]}
## Denek 0'ın göğsündeki yaranın karelerdeki yeri, ayak ortasından (`yeralti.py` yazar); görünmeyen karede sıfır.
const YARA := {&"idle": [Vector2(6, -49), Vector2(6, -49), Vector2(6, -49), Vector2(5, -50)], &"walk": [Vector2(6, -48), Vector2(6, -50), Vector2(6, -50), Vector2(6, -49), Vector2(5, -48), Vector2(5, -48)], &"attack": [Vector2(5, -50), Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2(16, -44), Vector2(11, -46), Vector2(6, -49)], &"hit": [Vector2(2, -51), Vector2(6, -49)], &"death": [Vector2(-1, -48), Vector2(-4, -46), Vector2(2, -46), Vector2(7, -34)], &"cekil": [Vector2(8, -46), Vector2(8, -48), Vector2(8, -48), Vector2(8, -48), Vector2(8, -48), Vector2(8, -48)]}
## Her gelişte büyüyen boyu ve çizim adı.
const BOY: Array[float] = [1.0, 1.12, 1.24, 1.36]
const YURUYEN := {idle = [4, 5, true], walk = [6, 6, true], attack = [6, 10, false], hit = [2, 10, false], death = [6, 10, false]}
const KOSAN := {run = [6, 14, true], walk = [6, 8, true], attack = [6, 14, false], hit = [2, 12, false], death = [6, 12, false]}

## El sallama: araç giderken kalanlar.
const EL := [2, 3, true]
## Rolün çizim adı.
const ROL := {&"basibos": "villager", &"bos": "villager", &"cekic": "worker", &"silah": "soldier"}

static var _kareler := {}
static var _isiklar := {}


static func karakter(ad: String, tablo: Dictionary) -> SpriteFrames:
	if not _kareler.has(ad):
		var f := SpriteFrames.new()
		f.remove_animation(&"default")
		for anim: String in tablo:
			_ekle(f, anim, load("res://assets/karakter/%s_%s.png" % [ad, anim]), tablo[anim])
		_kareler[ad] = f
	return _kareler[ad]


static func denek(boy: int) -> SpriteFrames:
	return karakter("denek" if boy == 0 else "denek%d" % (boy + 1), DENEK)


static func efekt(ad: String, sayi: int, hiz: float, dongu: bool) -> SpriteFrames:
	if not _kareler.has(ad):
		var f := SpriteFrames.new()
		f.remove_animation(&"default")
		_ekle(f, "o", load("res://assets/efekt/%s.png" % ad), [sayi, hiz, dongu])
		_kareler[ad] = f
	return _kareler[ad]


static func _ekle(f: SpriteFrames, anim: String, doku: Texture2D, b: Array) -> void:
	f.add_animation(anim)
	f.set_animation_speed(anim, b[1])
	f.set_animation_loop(anim, b[2])
	var w := doku.get_width() / int(b[0])
	for i in int(b[0]):
		var a := AtlasTexture.new()
		a.atlas = doku
		a.region = Rect2(i * w, 0, w, doku.get_height())
		f.add_frame(anim, a)


## Alt kenarı y=0'a oturan sabit çizim; `kare` sayısı birden çoksa yan yana kareler.
static func dur(yol: String, kare := 1) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/%s.png" % yol)
	s.hframes = kare
	s.offset.y = -s.texture.get_height() * 0.5
	return s


## Ayak altındaki ince gölge.
static func golge() -> Texture2D:
	if not _isiklar.has("golge"):
		var img := Image.create(24, 3, false, Image.FORMAT_RGBA8)
		for y in 3:
			for x in range(1 + absi(y - 1) * 4, 23 - absi(y - 1) * 4):
				img.set_pixel(x, y, Color(0.06, 0.04, 0.04, 0.42))
		_isiklar["golge"] = ImageTexture.create_from_image(img)
	return _isiklar["golge"]


## Basamaklı yuvarlak ışık dokusu (yumuşak geçiş yerine halkalar: piksel dili).
static func isik(r: int) -> Texture2D:
	if not _isiklar.has(r):
		var img := Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
		var kat := 7.0 if r < 60 else 14.0                  # büyük ışıkta halka çizgisi belirmesin
		for y in r * 2:
			for x in r * 2:
				var d := Vector2(x - r + 0.5, y - r + 0.5).length() / r
				var k := floorf(clampf(1.0 - d, 0.0, 1.0) * kat + (0.5 if (x + y) % 2 == 0 else 0.0)) / kat
				img.set_pixel(x, y, Color(1, 1, 1, k * k))
		_isiklar[r] = ImageTexture.create_from_image(img)
	return _isiklar[r]

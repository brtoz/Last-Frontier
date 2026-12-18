extends Node
## V1 karakter varlıkları: kare dosyaları sözleşmeye (S raporu) ve Art Bible 5, 6, 9'a uyuyor mu?

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

# Art Bible 5: animasyon → [kare, fps, döngü]
const PLAYER := {"idle": [4, 5, true], "walk": [6, 10, true], "run": [6, 14, true], "interact": [4, 8, false], "injured": [2, 6, false], "death": [6, 10, false]}
const UNIT := {"idle": [4, 5, true], "walk": [6, 10, true], "work": [6, 8, true], "attack": [6, 12, false], "defend": [3, 6, true], "injured": [2, 6, false], "death": [6, 10, false]}
const WALKER := {"idle": [4, 5, true], "walk": [6, 6, true], "attack": [6, 10, false], "hit": [2, 10, false], "death": [6, 10, false]}
const RUNNER := {"idle": [4, 6, true], "walk": [6, 8, true], "run": [6, 14, true], "attack": [6, 14, false], "hit": [2, 12, false], "death": [6, 12, false]}
const BRUTE := {"idle": [4, 4, true], "walk": [6, 6, true], "run": [6, 10, true], "attack": [8, 10, false], "hit": [2, 8, false], "death": [8, 8, false]}
const SPITTER := {"idle": [4, 5, true], "walk": [6, 7, true], "attack": [6, 10, false], "hit": [2, 10, false], "death": [6, 10, false]}
const DENEK0 := {"idle": [4, 5, true], "walk": [6, 7, true], "run": [6, 12, true], "attack": [8, 10, false], "hit": [2, 10, false], "death": [8, 8, false]}

func _expected() -> Array:
	return [
		["characters", "player", 48, PLAYER],
		["units", "worker", 48, UNIT],
		["units", "soldier", 48, UNIT],
		["units", "doctor", 48, UNIT],
		["units", "engineer", 48, UNIT],
		["zombies", "walker", 48, WALKER],
		["zombies", "runner", 48, RUNNER],
		["zombies", "brute", 64, BRUTE],
		["zombies", "spitter", 48, SPITTER],
		["zombies", "denek0", 64, DENEK0],
	]

func run() -> int:
	for e in _expected():
		_check_asset(e[0], e[1], e[2], e[3])
	return failures

func _check_asset(cat: String, id: String, size: int, spec: Dictionary) -> void:
	var path := "res://assets/%s/%s/%s_frames.tres" % [cat, id, id]
	check(ResourceLoader.exists(path), "%s var" % path)
	if not ResourceLoader.exists(path):
		return
	var sf := load(path) as SpriteFrames
	check(sf != null, "%s SpriteFrames" % id)
	if sf == null:
		return
	var names := sf.get_animation_names()
	check(names.size() == spec.size(), "%s: animasyon sayısı %d (beklenen %d)" % [id, names.size(), spec.size()])
	check(names.size() <= 8, "%s: en çok 8 animasyon (Art Bible 9)" % id)
	var images := {}
	for anim: String in spec:
		var want: Array = spec[anim]
		if not sf.has_animation(anim):
			check(false, "%s: '%s' animasyonu yok" % [id, anim])
			continue
		var count := sf.get_frame_count(anim)
		check(count == want[0], "%s.%s: %d kare (beklenen %d)" % [id, anim, count, want[0]])
		check(count <= 8, "%s.%s: en çok 8 kare" % [id, anim])
		check(is_equal_approx(sf.get_animation_speed(anim), float(want[1])), "%s.%s: FPS %s (beklenen %d)" % [id, anim, sf.get_animation_speed(anim), want[1]])
		check(sf.get_animation_loop(anim) == want[2], "%s.%s: döngü %s" % [id, anim, want[2]])
		for i in count:
			check(is_equal_approx(sf.get_frame_duration(anim, i), 1.0), "%s.%s[%d]: kare süresi 1" % [id, anim, i])
			var tex := sf.get_frame_texture(anim, i)
			check(tex != null and tex.get_width() == size and tex.get_height() == size, "%s.%s[%d]: kare %dx%d" % [id, anim, i, size, size])
			var at := tex as AtlasTexture
			if at == null or at.atlas == null:
				check(false, "%s.%s[%d]: AtlasTexture" % [id, anim, i])
				continue
			var src_path := at.atlas.resource_path
			check(src_path == "res://assets/%s/%s/%s_%s.png" % [cat, id, id, anim], "%s.%s: şerit yolu %s" % [id, anim, src_path])
			check(at.atlas.get_width() <= 1024 and at.atlas.get_height() <= 1024, "%s.%s: doku ≤ 1024" % [id, anim])
			check(at.atlas.get_height() == size and at.atlas.get_width() == size * count, "%s.%s: tek şerit %dx%d" % [id, anim, size * count, size])
			if not images.has(src_path):
				images[src_path] = at.atlas.get_image()
			var img: Image = images[src_path]
			if img == null:
				check(false, "%s.%s: görüntü okunamadı" % [id, anim])
				continue
			if img.is_compressed():
				img.decompress()
			_check_frame(img, at.region, "%s.%s[%d]" % [id, anim, i])

func _check_frame(img: Image, r: Rect2, label: String) -> void:
	var x0 := int(r.position.x)
	var y0 := int(r.position.y)
	var w := int(r.size.x)
	var h := int(r.size.y)
	var bottom := false
	var semi := 0
	var opaque := 0
	for y in h:
		for x in w:
			var a := img.get_pixel(x0 + x, y0 + y).a8
			if a != 0 and a != 255:
				semi += 1
			if a == 255:
				opaque += 1
				if y == h - 1:
					bottom = true
	check(opaque > 0, "%s: boş kare" % label)
	check(bottom, "%s: son satırda dolu piksel yok (ayak tabanı)" % label)
	check(semi == 0, "%s: %d yarı saydam piksel" % [label, semi])

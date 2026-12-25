extends Node
## Bölge ortamı kuralları (docs/ART-BIBLE.md, "Bölge ortamı"): `data/ambience/<bölge>/ortam.tres` olan her bölge
## kendiliğinden denetlenir; yeni bölge için bu dosya değişmez. Kaynakların yeri ve miktarı da burada korunur.

const DIR := "res://data/ambience/"
const REGIONS := "res://scenes/world/regions/"
const REFERENCE := "res://tests/veri/kaynak_yerleri.json"
const MAX_SHIFT := 120.0
## Yığın değil çevre nesnesi olması gereken türler.
const HARVESTED: Array[String] = ["wood", "metal", "food"]
const SHARED_DIR := "ortak"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	_test_pickups()
	for d in DirAccess.get_directories_at(DIR):
		if d != SHARED_DIR:
			_test_region(d)
	await _test_neighbours()
	return failures

func _region_scene(id: String) -> Region:
	return (load(REGIONS + id + ".tscn") as PackedScene).instantiate() as Region

func _background(r: Region) -> RegionBackground:
	for c in r.get_children():
		if c is RegionBackground:
			return c
	return null

func _pickups(r: Region) -> Array[ResourcePickup]:
	var out: Array[ResourcePickup] = []
	for p in r.find_children("*", "", true, false):
		if p is ResourcePickup:
			out.append(p)
	return out

func _local_x(r: Node, n: Node2D) -> float:
	var x := 0.0
	var at: Node = n
	while at != r:
		x += (at as Node2D).position.x
		at = at.get_parent()
	return x

## Kaynaklar özgün yerinden en çok 120 px oynar; tür, miktar, kullanım sayısı ve yenilenme değişmez.
func _test_pickups() -> void:
	var ref: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(REFERENCE))
	check(ref.size() >= 9, "kaynak dökümü okunur: %d" % ref.size())
	for id: String in ref:
		var r := _region_scene(id)
		var seen := {}
		for p in _pickups(r):
			seen[p.pickup_id] = [_local_x(r, p), p.resource_type, p.amount, p.uses, p.renews]
		check(seen.size() == (ref[id] as Dictionary).size(), "%s: kaynak sayısı aynı (%d)" % [id, seen.size()])
		for k: String in ref[id]:
			var a: Array = ref[id][k]
			check(seen.has(k), "%s: %s duruyor" % [id, k])
			if seen.has(k):
				var b: Array = seen[k]
				check(absf(float(a[0]) - float(b[0])) <= MAX_SHIFT, "%s/%s en çok %d px oynar: %.0f -> %.0f" % [id, k, int(MAX_SHIFT), a[0], b[0]])
				check(String(a[1]) == b[1] and int(a[2]) == b[2] and int(a[3]) == b[3] and bool(a[4]) == b[4], "%s/%s türü ve miktarı aynı: %s" % [id, k, b])
		r.free()

func _tex_ok(t: Texture2D, what: String) -> void:
	check(t != null, what + ": doku var")
	if t != null:
		check(maxi(t.get_width(), t.get_height()) <= 1024, "%s: doku en çok 1024 px (%s)" % [what, t.get_size()])

func _tint_ok(c: Color, what: String) -> void:
	for v: float in [c.r, c.g, c.b]:
		check(v >= RegionAmbience.TINT_MIN and v <= RegionAmbience.TINT_MAX, "%s aile sınırında: %s" % [what, c])

func _test_region(id: String) -> void:
	var path := DIR + id + "/ortam.tres"
	check(ResourceLoader.exists(path), "%s: ortam.tres var" % id)
	var a := load(path) as RegionAmbience
	if a == null:
		check(false, "%s: ortam.tres bir RegionAmbience" % id)
		return
	check(a.palette != null and a.palette.hours.size() >= 4, "%s: saat renkleri var" % id)
	if a.open_sky:
		check(a.palette.resource_path == DIR + SHARED_DIR + "/saatler.tres", "%s: açık havada gökyüzü ortak" % id)
	_tint_ok(a.sky_tint, id + " gökyüzü")
	_tint_ok(a.haze_tint, id + " pus")
	_tint_ok(a.light_tint, id + " ışık")
	var last := -1.0
	var back := 0
	var front := 0
	for l in a.layers:
		var what := "%s katmanı %s" % [id, l.texture.resource_path.get_file() if l.texture != null else "?"]
		_tex_ok(l.texture, what)
		if l.front:
			front += 1
			check(l.speed > 1.0, what + " ön planda, dünyadan hızlı")
			continue
		check(front == 0, what + ": arka katmanlar ön plandan önce yazılır")
		check(l.speed < 1.0, what + " arkada, dünyadan yavaş")
		check(l.speed >= last, what + ": uzaktan yakına sıralı")
		last = l.speed
		back += 1
		if l.texture != null and l.drift == 0.0:
			check(l.bottom >= 0.0, what + " zeminin altına oturur, arası boş kalmaz")
			check(l.texture.get_width() == 1024, what + ": genişlik 1024")
	check(back >= 3 and back <= 7 and front <= 1, "%s: katman sayısı bütçede (%d arka, %d ön)" % [id, back, front])
	_tex_ok(a.ground, id + " zemini")
	_tex_ok(a.ground_front, id + " ön otu")
	for p in a.props:
		_tex_ok(p.texture, id + " süsü")
	check(is_equal_approx(a.camera_offset_y, RegionAmbience.new().camera_offset_y), "%s: kamera yüksekliği ortak" % id)
	check(a.border != null, "%s: sınır çizimi var" % id)
	var r := _region_scene(id)
	check(_background(r) != null and _background(r).ambience == a, "%s: sahnedeki arka plan bu ortamı kullanır" % id)
	for p in a.props:
		for x in Array(p.at) + Array(p.mirrored_at):
			check(x >= 0.0 and x <= r.width, "%s: süs bölgenin içinde (%s)" % [id, x])
	for k in _pickups(r):
		if not k.resource_type in HARVESTED:
			continue
		check(k.source != null, "%s/%s yerde yığın değil çevre nesnesi" % [id, k.pickup_id])
		if k.source != null:
			var w := "%s/%s kaynağı" % [id, k.pickup_id]
			_tex_ok(k.source.texture, w)
			check(k.source.texture.get_width() % 3 == 0, w + " üç eşit kare")
			_frames_differ(k.source, w)
	r.free()

## Dolu, yarı ve boş gözle ayrılır; boş karede de nesnenin gövdesi durur.
func _frames_differ(s: HarvestSource, what: String) -> void:
	var img := s.texture.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var w := int(s.frame_size().x)
	var h := int(s.frame_size().y)
	var count := [0, 0, 0]
	var diff := [0, 0]
	for y in h:
		for x in w:
			var c: Array[Color] = [img.get_pixel(x, y), img.get_pixel(x + w, y), img.get_pixel(x + w * 2, y)]
			for i in 3:
				if c[i].a > 0.5:
					count[i] += 1
			for i in 2:
				if c[i] != c[i + 1]:
					diff[i] += 1
	check(count[2] > 20, what + " boşken de görünür: %d px" % count[2])
	for i in 2:
		check(diff[i] > count[0] * 0.04, "%s: kare %d ile %d ayrılır (%d px)" % [what, i, i + 1, diff[i]])

## Sınır: ortamı olan iki komşu tam çizgide buluşur ve tek koru konur; öbür yanda taşma sürer.
func _test_neighbours() -> void:
	for both in [false, true]:
		var world := Node2D.new()
		var left := _region_scene("baslangic")
		var right := _region_scene("kasaba")
		var amb := _background(left).ambience
		_background(right).ambience = amb if both else null
		left.position.x = 0.0
		right.position.x = left.width
		world.add_child(left)
		world.add_child(right)
		add_child(world)
		await get_tree().process_frame
		var lv := _background(left).view
		check(lv != null and is_equal_approx(lv.area.x, -amb.overlap), "komşusuz yan taşar: %s" % lv.area)
		if both:
			var rv := _background(right).view
			var mid := left.width
			check(lv.sides[1] == RegionAmbienceView.Edge.UNDER and rv.sides[0] == RegionAmbienceView.Edge.OVER, "ağaçta sonra gelen üstte belirir: %s %s" % [lv.sides, rv.sides])
			check(is_equal_approx(rv.area.x, mid) and lv.area.y > mid and lv.area.y < mid + 400.0, "geçiş sınır çizgisinde: %s %s" % [lv.area, rv.area])
			check(is_nan(lv.border_at(1)) and is_equal_approx(rv.border_at(0), mid), "sınırda tek koru")
		else:
			check(is_equal_approx(lv.area.y, left.width + amb.overlap), "ortamı olmayan komşuya taşar: %s" % lv.area)
		world.queue_free()
		await get_tree().process_frame

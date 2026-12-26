extends Node
## Bütün harita tek dünya (KARARLAR 118): her bölgenin ortamı vardır, hiçbir yerde boşta kaynak yığını kalmaz
## (karşılaşma ödülleri de çevre nesnesidir), her bölge sınırında tek koru durur, menü ve panolar aynı üreticidendir.

const MAP := preload("res://scenes/world/test_map.tscn")
const GENERATOR := "res://tools/art/ortam/panolar.py"

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	var map := MAP.instantiate()
	add_child(map)
	for i in 3:
		await get_tree().process_frame
	var regions: Array[Region] = []
	for r in map.find_children("*", "Node2D", true, false):
		if r is Region:
			regions.append(r)
	regions.sort_custom(func(a: Region, b: Region) -> bool: return a.position.x < b.position.x)
	check(regions.size() == 9, "dokuz bölge: %d" % regions.size())
	for r in regions:  # uzak bölgelerin ortamı uykudadır; kurallar hepsinde sınanır
		r.set_active(true)
		_background(r).wake()
	_test_no_placeholder(regions)
	_test_ambience(regions)
	_test_no_piles(map)
	_test_borders(regions)
	_test_memory(regions)
	_test_sleep(regions)
	_test_pictures()
	map.queue_free()
	await get_tree().process_frame
	return failures

func _background(r: Region) -> RegionBackground:
	for c in r.get_children():
		if c is RegionBackground:
			return c as RegionBackground
	return null

func _view(r: Region) -> RegionAmbienceView:
	return _background(r).view

## Uzak bölge çizimini ve dokularını bırakır, yaklaşınca aynısını geri alır; örtülen aralıkta düz `Sky` boyanmaz.
func _test_sleep(regions: Array[Region]) -> void:
	for r in regions:
		var amb := _background(r).ambience
		var before := amb.layers.map(func(l: AmbienceLayer) -> String: return l.texture.resource_path)
		var weak: WeakRef = weakref(amb.layers[amb.layers.size() - 1].texture)
		r.set_active(false)
		check(_view(r) == null and not amb.is_loaded() and amb.ground == null, "%s uzaktayken dokularını bırakır" % r.id)
		check(not amb._dropped.any(func(d: Array) -> bool: return d[0] == amb), "%s: ortam kendini tutmaz (bellek döngüsü)" % r.id)
		check(weak.get_ref() == null, "%s: bırakılan doku bellekten çıkar" % r.id)
		r.set_active(true)
		_background(r).wake()
		check(_view(r) != null and amb.is_loaded() and amb.ground != null, "%s yaklaşınca geri gelir" % r.id)
		check(amb.layers.map(func(l: AmbienceLayer) -> String: return l.texture.resource_path) == before, "%s: dokular aynı" % r.id)
	for r in regions:
		_view(r)._sky_wait = 0  # ekransız koşuda gökyüzü dokusu beklenmez
	var x := regions[3].position.x
	check(RegionAmbienceView.covers(x - 330.0, x + 330.0) and RegionAmbienceView.covers(x + 900.0, x + 1500.0), "gökyüzü sınırda da kesintisiz")
	check(not RegionAmbienceView.covers(-14000.0, -13300.0), "haritanın dışını düz zemin örter")

## Uykudaki bölge etkinleşirken eski renk blokları bir an bile çizilmez (uzak bölgede açılan kayıt).
func _test_no_placeholder(regions: Array[Region]) -> void:
	for r in regions:
		var bg := _background(r)
		bg.sleep()
		check(not bg.draws_placeholder(), "%s uyurken yer tutucu çizmez" % r.id)
		bg.wake()
		check(not bg.draws_placeholder(), "%s uyanınca yer tutucu çizmez" % r.id)

func _test_ambience(regions: Array[Region]) -> void:
	for r in regions:
		check(_view(r) != null, "%s bölgesinin ortamı var" % r.id)

func _test_no_piles(map: Node) -> void:
	var points := map.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n is EncounterPoint)
	check(points.size() >= 20, "karşılaşma noktaları bulundu: %d" % points.size())
	for e: EncounterPoint in points:
		e._make_reward()
	var n := 0
	for node in map.find_children("*", "", true, false):
		var p := node as ResourcePickup
		if p == null or p.is_queued_for_deletion():
			continue
		n += 1
		check(p.source != null and p.harvest_visual() != null, "%s yerde yığın değil: %s (%s)" % [p.resource_type, p.pickup_id, p.get_path()])
	check(n >= 120, "bütün kaynaklar ve ödüller denetlendi: %d" % n)

## Komşu iki bölgenin arasında tam bir sınır çizimi vardır; ikisi de çizgiyi örter, arada boşluk kalmaz.
func _test_borders(regions: Array[Region]) -> void:
	for i in regions.size() - 1:
		var a := _view(regions[i])
		var b := _view(regions[i + 1])
		var x := regions[i + 1].position.x
		var w := "%s/%s sınırı" % [regions[i].id, regions[i + 1].id]
		check(is_equal_approx(regions[i].position.x + regions[i].width, x), w + ": bölgeler bitişik")
		if a == null or b == null:
			continue
		check(is_nan(a.border_at(1)) != is_nan(b.border_at(0)), w + ": tek koru")
		check(a.area.y >= x and b.area.x <= x, w + ": arada boşluk yok (%s %s)" % [a.area, b.area])
		_test_joins(a, b, x, w)

## Sınırda hiçbir nesne yarı saydam ya da yarım kalmaz: yakın katmanlar nesne aralarında biter ve birbirine değer, uzak
## katman ufka iner; kapalı mekânda ikisi de çizgide kesilir. Bütün şeritler tam sayı piksele oturur.
func _test_joins(a: RegionAmbienceView, b: RegionAmbienceView, x: float, w: String) -> void:
	var open := a.ambience.open_sky and b.ambience.open_sky
	for i in 2:
		var v: RegionAmbienceView = [a, b][i]
		for e: Array in v._layers:
			var s := e[0] as RegionAmbienceView.Strip
			var l := e[1] as AmbienceLayer
			var what := "%s, %s" % [w, l.texture.resource_path]
			check(s.origin == roundf(s.origin) and s.x0 == roundf(s.x0) and s.x1 == roundf(s.x1), what + ": tam sayı piksel (%s %s)" % [s.x0, s.x1])
			check(l.alpha == 1.0 or l.drift > 0.0, what + ": yarı saydam olan yalnız bulut ve sis")
			if not open or l.drift > 0.0:
				continue
			check(l.cells.is_empty() != l.cuts_end.is_empty(), what + ": sınır ölçüsü yazılı (tools/art/ortam/birlesim.py)")
			if not l.cells.is_empty():
				check(is_equal_approx(s.borders.y if i == 0 else s.borders.x, x), what + ": sınırda ufka iner")
				continue
			var end := s.x1 if i == 0 else s.x0
			var cuts := l.cuts_end if i == 0 else l.cuts_start
			var at := posmod(int(end - s.origin), l.texture.get_width())
			var found := false
			for k in range(0, cuts.size(), 2):
				found = found or cuts[k] == at
			check(found, what + ": nesnelerin arasında biter (%d)" % at)
			check(absf(end - x * l.speed) <= 460.0, what + ": birleşim sınırın yakınında (%.0f)" % (end - x * l.speed))
	if open:
		for speed: float in [0.28, 0.55, 0.82, 1.25]:
			var gap := _edge(b, speed, false) - _edge(a, speed, true)
			check(gap <= 420.0, "%s: %.2f hızlı katmanlar arasında büyük boşluk yok (%.0f)" % [w, speed, gap])

func _edge(v: RegionAmbienceView, speed: float, end: bool) -> float:
	for e: Array in v._layers:
		if is_equal_approx((e[1] as AmbienceLayer).speed, speed):
			var s := e[0] as RegionAmbienceView.Strip
			return s.x1 if end else s.x0
	return 0.0

## Bellek: ortamı olan bölge eski `layer_*` dokularını, ara sahne listesi de panoları açılışta yüklemez.
func _test_memory(regions: Array[Region]) -> void:
	for r in regions:
		for n in r.find_children("*", "Node2D", true, false):
			if n is RegionBackground:
				check(not (n as RegionBackground).uses_textures(), "%s eski katman dokularını yüklemiyor" % r.id)
	for f in DirAccess.get_files_at("res://data/story/cutscenes/"):
		if f.ends_with(".tres"):
			check(not FileAccess.get_file_as_string("res://data/story/cutscenes/" + f).contains("type=\"Texture2D\""), "%s panoları yolla tutuyor" % f)

func _test_pictures() -> void:
	var gen := FileAccess.get_file_as_string(GENERATOR)
	check(gen.contains("def menu_bg()"), "menü sahnesi ortak üreticiden")
	for f in DirAccess.get_files_at("res://assets/story/cutscenes/"):
		if f.ends_with(".png"):
			check(gen.contains("def %s()" % f.get_basename()), "%s ortak üreticiden" % f)

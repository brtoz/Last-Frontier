extends Node
## V2: bina ve nesne varlıklarının sözleşme testi (S raporu "beklenen kare dosyaları", Art Bible 5-7, 9).
## Her kare dosyası yükleniyor mu, animasyon/kare/FPS/döngü doğru mu, kare boyutu, taban satırı,
## alfa yalnızca 0/255, doku ve animasyon bütçesi.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

# animasyon -> [kare, fps, döngü]
const BUILD_STD := {
	"construction": [4, 4, false],
	"damaged": [1, 1, true],
	"destroyed": [6, 12, false],
}

# kimlik -> [genişlik, yükseklik, seviye sayısı, idle kare, idle fps]
const BUILDINGS := {
	"wall": [24, 72, 3, 1, 1],
	"watchtower": [48, 168, 3, 1, 1],
	"storage": [96, 84, 3, 1, 1],
	"farm": [120, 72, 3, 2, 3],
	"engineering_workshop": [120, 96, 1, 4, 6],
	"ammo_workshop": [96, 96, 3, 4, 6],
	"hospital": [144, 108, 1, 1, 1],
	"research_desk": [72, 72, 1, 1, 1],
}

# kimlik -> [genişlik, yükseklik, {animasyon: [kare, fps, döngü]}]
const PICKUP := {"idle": [2, 3, true]}
const STILL := {"idle": [1, 1, true]}
const OBJECTS := {
	"wood_pickup": [24, 24, PICKUP],
	"metal_pickup": [24, 24, PICKUP],
	"food_pickup": [24, 24, PICKUP],
	"ammo_pickup": [24, 24, PICKUP],
	"medicine_pickup": [24, 24, PICKUP],
	"fuel_pickup": [24, 24, PICKUP],
	"supply_cache": [48, 48, {"idle": [1, 1, true], "open": [1, 1, true]}],
	"debris": [72, 60, STILL],
	"barricade": [96, 84, STILL],
	"broken_bridge": [120, 48, STILL],
	"checkpoint_gate": [96, 96, STILL],
	"locked_door": [72, 108, STILL],
	"vehicle_wreck": [96, 42, STILL],
	"vehicle": [96, 42, STILL],
	"vehicle_sign": [24, 48, STILL],
	"document": [24, 24, PICKUP],
	"story_point": [24, 48, STILL],
	"survivor_camp": [72, 54, STILL],
	"stand_weapon": [48, 48, STILL],
	"dropped_weapon": [24, 36, PICKUP],
	"stand_tool": [48, 48, STILL],
	"stand_apron": [48, 48, STILL],
}

func run() -> int:
	for id in BUILDINGS:
		var b: Array = BUILDINGS[id]
		check(int(b[0]) % 8 == 0, "%s: genişlik 8'in katı" % id)
		var anims := BUILD_STD.duplicate()
		anims["idle"] = [b[3], b[4], true]
		if int(b[2]) >= 3:
			anims["idle_2"] = [b[3], b[4], true]
			anims["idle_3"] = [b[3], b[4], true]
		_check_asset("buildings", id, b[0], b[1], anims)
	for id in OBJECTS:
		var o: Array = OBJECTS[id]
		_check_asset("environment", id, o[0], o[1], o[2])
	# S'nin yedek kuralı: seviyesi olmayan binada idle_2/idle_3 yok
	var hosp: SpriteFrames = load("res://assets/buildings/hospital/hospital_frames.tres")
	check(hosp != null and not hosp.has_animation(&"idle_2"), "hastanede idle_2 olmamalı")
	# zemin karoları (isteğe bağlı, Art Bible 7): 16x16, alfa 0/255
	for t in ["top_a", "top_b", "top_c", "fill", "edge_l", "edge_r"]:
		var gp := "res://assets/environment/ground/ground_%s.png" % t
		var gi := Image.load_from_file(ProjectSettings.globalize_path(gp))
		check(gi != null and gi.get_width() == 16 and gi.get_height() == 16, "%s 16x16 değil" % gp)
		if gi:
			var bad := 0
			for y in gi.get_height():
				for x in gi.get_width():
					var a := gi.get_pixel(x, y).a8
					if a != 0 and a != 255:
						bad += 1
			check(bad == 0, "%s: yarı saydam piksel" % gp)
	return failures

func _check_asset(kat: String, id: String, w: int, h: int, anims: Dictionary) -> void:
	var tres := "res://assets/%s/%s/%s_frames.tres" % [kat, id, id]
	var png := "res://assets/%s/%s/%s.png" % [kat, id, id]
	check(ResourceLoader.exists(tres), "%s yok" % tres)
	if not ResourceLoader.exists(tres):
		return
	var res: Resource = load(tres)
	check(res is SpriteFrames, "%s SpriteFrames değil" % tres)
	if not res is SpriteFrames:
		return
	var sf: SpriteFrames = res
	var img := Image.load_from_file(ProjectSettings.globalize_path(png))
	check(img != null and not img.is_empty(), "%s okunamadı" % png)
	if img == null or img.is_empty():
		return
	check(img.get_width() <= 1024 and img.get_height() <= 1024, "%s: doku 1024'ten büyük" % id)
	check(sf.get_animation_names().size() <= 8, "%s: 8'den çok animasyon" % id)
	# alfa yalnızca 0/255
	var semi := 0
	for y in img.get_height():
		for x in img.get_width():
			var a := img.get_pixel(x, y).a8
			if a != 0 and a != 255:
				semi += 1
	check(semi == 0, "%s: %d yarı saydam piksel" % [id, semi])
	for anim_name in anims:
		var spec: Array = anims[anim_name]
		var an := StringName(anim_name)
		check(sf.has_animation(an), "%s: '%s' animasyonu yok" % [id, anim_name])
		if not sf.has_animation(an):
			continue
		var n := sf.get_frame_count(an)
		check(n == int(spec[0]), "%s/%s: kare sayısı %d, beklenen %d" % [id, anim_name, n, spec[0]])
		check(n <= 8, "%s/%s: 8'den çok kare" % [id, anim_name])
		check(is_equal_approx(sf.get_animation_speed(an), float(spec[1])), "%s/%s: FPS %s, beklenen %s" % [id, anim_name, sf.get_animation_speed(an), spec[1]])
		check(sf.get_animation_loop(an) == bool(spec[2]), "%s/%s: döngü yanlış" % [id, anim_name])
		for i in n:
			check(is_equal_approx(sf.get_frame_duration(an, i), 1.0), "%s/%s/%d: kare süresi eşit değil" % [id, anim_name, i])
			var tex := sf.get_frame_texture(an, i) as AtlasTexture
			check(tex != null, "%s/%s/%d: AtlasTexture değil" % [id, anim_name, i])
			if tex == null:
				continue
			check(tex.atlas != null and tex.atlas.resource_path == png, "%s/%s/%d: doku yolu %s" % [id, anim_name, i, tex.atlas.resource_path if tex.atlas else "yok"])
			var r := tex.region
			check(int(r.size.x) == w and int(r.size.y) == h, "%s/%s/%d: kare %s, beklenen %dx%d" % [id, anim_name, i, r.size, w, h])
			# taban: karenin son satırında dolu piksel
			var base := false
			var yy := int(r.position.y) + h - 1
			for x in range(int(r.position.x), int(r.position.x) + w):
				if img.get_pixel(x, yy).a8 == 255:
					base = true
					break
			check(base, "%s/%s/%d: son satır boş (taban)" % [id, anim_name, i])

extends Node
## Y2 geçici içerik çıkarma betiği: `data/` altındaki görünen metinleri toplar (MIMARI: Yerelleştirme).
## Y1'in `tools/i18n/extract.gd --content` betiği gelince ona uyumlanacak; aynı anahtar listesini vermeli.
##
## Kullanım (proje kökünden):
##   godot --headless --path . res://tools/i18n/content_extract.tscn -- [--out=dosya.pot] [--check=locale/en_content.po]
## (Sahne olarak çalışır ki autoload'lar ve sınıf adları hazır olsun; --script kipinde veri betikleri derlenmiyor.)
## --out verilmezse .pot standart çıktıya yazılır. --check: .po'da eksik, boş ve fazla anahtarları listeler
## (bir sorun varsa çıkış kodu 1).
##
## Testler `collect()` işlevini doğrudan çağırır: { "kaynak metin": ["res://data/...:alan", ...] }.

const DATA_DIR := "res://data"
## Görünen metin taşıyan alan adları (bütün veri sınıflarında aynı anlam).
const TEXT_FIELDS: PackedStringArray = ["title", "description", "day_description", "text", "display_name", "unlock_hint"]
## Diyalog satırı sözlüğündeki görünen anahtarlar.
const LINE_KEYS: PackedStringArray = ["speaker", "text"]
## Diyalog seçenekleri.
const CHOICE_FIELDS: PackedStringArray = ["choices"]
## Sonsöz (EpilogueData): bütün String alanları görünür (başlıklar dahil).
const ALL_STRINGS_CLASSES: PackedStringArray = ["EpilogueData"]
## Veri dosyalarından önce yüklenecek betikler (bkz. collect()).
const WARMUP_SCRIPTS: PackedStringArray = ["res://scripts/research/research_manager.gd"]
## Veride olmayan ama veri gibi diyalog kutusunda gösterilen metinler: [betik, alan/sabit adı].
const CODE_CONTENT: Array = [
	["res://scripts/story/story_director.gd", "NOTES_SPEAKER"],
	["res://scripts/story/story_director.gd", "notes_intro"],
]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var out_path := ""
	var check_path := ""
	for a in args:
		if a.begins_with("--out="):
			out_path = a.trim_prefix("--out=")
		elif a.begins_with("--check="):
			check_path = a.trim_prefix("--check=")
	var entries := collect()
	var pot := to_pot(entries)
	if out_path == "":
		print(pot)
	else:
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(pot)
		f.close()
		print("%d anahtar → %s" % [entries.size(), out_path])
	var code := 0
	if check_path != "":
		code = check_po(entries, check_path)
	get_tree().quit(code)


## Bütün görünen içerik metinleri: { msgid: PackedStringArray(kaynaklar) }. Sıra: dosya yolu sırası.
static func collect() -> Dictionary:
	var out := {}
	# Döngüsel bağımlılık (building_data → research_manager → research_tree → hospital.tres → building_data):
	# oyundaki gibi önce araştırma yöneticisi derlensin, yoksa bina verisi tek başına yüklenemiyor.
	for warm in WARMUP_SCRIPTS:
		if ResourceLoader.exists(warm):
			load(warm)
	var files: PackedStringArray = []
	_list_tres(DATA_DIR, files)
	files.sort()
	for path in files:
		var res := load(path)
		if res == null:
			continue
		_walk(res, path, out, {})
	# Sahnelere gömülü görünen adlar (depolar, engeller, hikâye noktaları; koordinatör, Aşama 8 entegrasyonu).
	_scan_scenes("res://scenes/world", out)
	for pair in CODE_CONTENT:
		var script := load(pair[0]) as GDScript
		if script == null:
			continue
		var consts := script.get_script_constant_map()
		var value: Variant = consts.get(pair[1], null)
		if value == null:
			value = script.get_property_default_value(pair[1])
		if value is String:
			_add(out, value, "%s:%s" % [pair[0], pair[1]])
	return out


static func _scan_scenes(dir_path: String, out: Dictionary) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	var re := RegEx.new()
	re.compile('^(title|display_name|description|day_description|unlock_hint) = "((?:[^"\\\\]|\\\\.)*)"$')
	for f in dir.get_files():
		if not f.ends_with(".tscn"):
			continue
		var path := dir_path.path_join(f)
		var text := FileAccess.get_file_as_string(path)
		for line in text.split("\n"):
			var m := re.search(line)
			if m != null:
				_add(out, m.get_string(2).c_unescape(), path)
	for d in dir.get_directories():
		_scan_scenes(dir_path.path_join(d), out)


static func _list_tres(dir_path: String, files: PackedStringArray) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for f in dir.get_files():
		if f.ends_with(".tres"):
			files.append(dir_path.path_join(f))
	for d in dir.get_directories():
		_list_tres(dir_path.path_join(d), files)


static func _class_of(res: Resource) -> String:
	var s := res.get_script() as Script
	return String(s.get_global_name()) if s != null else ""


static func _walk(res: Resource, src: String, out: Dictionary, seen: Dictionary) -> void:
	if res == null or seen.has(res.get_instance_id()):
		return
	seen[res.get_instance_id()] = true
	# Başka bir veri dosyası (ör. görevin diyaloğu) kendi yolunda taranır.
	if res.resource_path != "" and not res.resource_path.contains("::") and res.resource_path != src:
		return
	var cls := _class_of(res)
	var all_strings := cls in ALL_STRINGS_CLASSES
	for p in res.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var pname: String = p.name
		var v: Variant = res.get(pname)
		var where := "%s:%s" % [src, pname]
		if v is String:
			if all_strings or pname in TEXT_FIELDS:
				_add(out, v, where)
		elif v is PackedStringArray:
			if pname in CHOICE_FIELDS:
				for s in v:
					_add(out, s, where)
		elif v is Resource:
			_walk_sub(v, src, out, seen)
		elif v is Array:
			for item in v:
				if item is Dictionary:
					for k in LINE_KEYS:
						if item.has(k) and item[k] is String:
							_add(out, item[k], "%s:%s.%s" % [src, pname, k])
				elif item is Resource:
					_walk_sub(item, src, out, seen)


static func _walk_sub(res: Resource, src: String, out: Dictionary, seen: Dictionary) -> void:
	if res is Script or res is PackedScene or res is Texture2D or res is AudioStream:
		return
	_walk(res, src, out, seen)


static func _add(out: Dictionary, text: String, where: String) -> void:
	if text.strip_edges() == "":
		return
	# PackedStringArray değer tipidir: kopyaya eklenir, geri yazılır.
	var arr: PackedStringArray = out.get(text, PackedStringArray())
	arr.append(where)
	out[text] = arr


## gettext kaçışı: ters bölü, tırnak, satır sonu, sekme.
static func po_escape(s: String) -> String:
	return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\t", "\\t")


static func to_pot(entries: Dictionary) -> String:
	var lines: PackedStringArray = [
		"# Son Sınır içerik metinleri (data/). tools/i18n/content_extract.gd üretir.",
		"msgid \"\"",
		"msgstr \"\"",
		"\"Content-Type: text/plain; charset=UTF-8\\n\"",
		"",
	]
	for k in entries:
		for w in entries[k]:
			lines.append("#: " + String(w))
		lines.append("msgid \"%s\"" % po_escape(k))
		lines.append("msgstr \"\"")
		lines.append("")
	return "\n".join(lines)


## Basit .po okuyucu: { msgid: msgstr } (çok satırlı dizeler ve kaçışlar desteklenir; başlık hariç).
static func parse_po(path: String) -> Dictionary:
	var result := {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return result
	var cur_id := ""
	var cur_str := ""
	var mode := ""
	var has_entry := false
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line.begins_with("msgid "):
			if has_entry and cur_id != "":
				result[cur_id] = cur_str
			cur_id = _po_unquote(line.substr(6))
			cur_str = ""
			mode = "id"
			has_entry = true
		elif line.begins_with("msgstr "):
			cur_str = _po_unquote(line.substr(7))
			mode = "str"
		elif line.begins_with("\""):
			if mode == "id":
				cur_id += _po_unquote(line)
			elif mode == "str":
				cur_str += _po_unquote(line)
	if has_entry and cur_id != "":
		result[cur_id] = cur_str
	return result


static func _po_unquote(q: String) -> String:
	q = q.strip_edges()
	if q.length() < 2:
		return ""
	q = q.substr(1, q.length() - 2)
	var out := ""
	var i := 0
	while i < q.length():
		var c := q[i]
		if c == "\\" and i + 1 < q.length():
			var n := q[i + 1]
			match n:
				"n": out += "\n"
				"t": out += "\t"
				"\"": out += "\""
				"\\": out += "\\"
				_: out += n
			i += 2
			continue
		out += c
		i += 1
	return out


static func check_po(entries: Dictionary, po_path: String) -> int:
	var po := parse_po(po_path)
	var missing := 0
	var empty := 0
	for k in entries:
		if not po.has(k):
			missing += 1
			print("EKSİK: ", po_escape(k))
		elif String(po[k]).strip_edges() == "":
			empty += 1
			print("BOŞ: ", po_escape(k))
	var extra := 0
	for k in po:
		if not entries.has(k):
			extra += 1
			print("FAZLA: ", po_escape(k))
	print("Anahtar: %d · eksik: %d · boş: %d · fazla: %d" % [entries.size(), missing, empty, extra])
	return 1 if missing + empty > 0 else 0

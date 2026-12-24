extends Node
## Y1: kaynak metin çıkarma (MIMARI: Yerelleştirme sözleşmesi). Anahtar = Türkçe kaynak metin.
##
## Arayüz kipi (varsayılan): `scripts/**.gd` içindeki `tr("…")`, `tx("…")`, `label_t("…")`, `button_t("…")`,
## `set_key(x, "…")` çağrıları ve sonunda `# i18n` yorumu olan satırlardaki bütün dizgeler; `scenes/**.tscn`
## düğümlerinde istem/etiket özellikleri (text, prompt, verb, action_verb, locked_hint, locked_reason…).
## İçerik kipi (`--content`, Y2): `data/**.tres` ve sahnelerdeki görünen veri metinleri: diyalog satırları ve
## konuşan adları, seçenekler, display_name, title, description, text, unlock_hint, sonsöz alanları.
##
## Çalıştırma (proje kökünde):
##   godot --headless --path . res://tools/i18n/extract.tscn -- [--content] [--pot yol] [--po yol] [--strict]
## Çıktı: `.pot` dosyası ve `.po`'daki eksik (çevirisi yok/boş) ve fazla (kaynakta artık yok) anahtar listesi.
## `--strict`: eksik anahtar varsa çıkış kodu 1.
## Testler mantığı doğrudan kullanır: `preload("res://tools/i18n/extract.gd").ui_keys()` vb.

const UI_POT := "res://tools/i18n/ui.pot"
const CONTENT_POT := "res://tools/i18n/content.pot"
const UI_PO := "res://locale/en_ui.po"
const CONTENT_PO := "res://locale/en_content.po"

const CODE_DIRS: Array[String] = ["res://scripts"]
const SCENE_DIRS: Array[String] = ["res://scenes"]
const DATA_DIRS: Array[String] = ["res://data"]
## İçerik kipinde atlanan veri klasörleri (görünen metin yok).
const DATA_SKIP: Array[String] = ["res://data/audio"]

## Sahne düğümlerinde arayüz metni sayılan özellikler.
const UI_NODE_PROPS: Array[String] = ["prompt", "verb", "action_verb", "locked_hint", "locked_reason",
		"label_text", "tooltip_text", "placeholder_text"]
## `text` yalnızca bu düğüm türlerinde arayüz metnidir.
const UI_TEXT_TYPES: Array[String] = ["Label", "Button", "RichTextLabel", "LineEdit", "CheckBox", "CheckButton"]
## Veri kaynaklarında ve sahne düğümlerinde görünen metin taşıyan özellikler.
const CONTENT_PROPS: Array[String] = ["display_name", "title", "description", "day_description", "text", "unlock_hint", "speaker",
		"hint", "subtitle", "short_effect"]
## Görünmeyen kimlik taşıyan alanlar: betik adı → alanlar (kaydın her satırında görünen konuşmacı adı ayrıca var).
const CONTENT_IDS := {"recording_data.gd": ["speaker"]}
## Tamamı görünen metin olan kaynak betikleri (her String özelliği alınır).
const CONTENT_ALL_SCRIPTS: Array[String] = ["epilogue_data.gd"]

const CALL_RE := "\\b(?:tr|tx|label_t|button_t)\\(\\s*\"((?:[^\"\\\\]|\\\\.)*)\""
const SET_KEY_RE := "\\bset_key\\([^,()]+,\\s*\"((?:[^\"\\\\]|\\\\.)*)\""
const LIT_RE := "(&?)\"((?:[^\"\\\\]|\\\\.)*)\""
const MARK := "# i18n"
const PRELOAD_FIRST: Array[String] = ["res://scripts/research/research_manager.gd"]

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var content := args.has("--content")
	var pot := _arg(args, "--pot", CONTENT_POT if content else UI_POT)
	var po := _arg(args, "--po", CONTENT_PO if content else UI_PO)
	var keys := content_keys() if content else ui_keys()
	write_pot(keys, pot)
	var cmp := compare_content(keys, load_po(po)) if content else compare(keys, load_po(po))
	print("[i18n] %s: %d anahtar → %s" % ["içerik" if content else "arayüz", keys.size(), pot])
	print("[i18n] %s: eksik %d, fazla %d" % [po, cmp.missing.size(), cmp.extra.size()])
	for k in cmp.missing:
		print("  EKSİK: %s   (%s)" % [k.c_escape(), ", ".join(PackedStringArray(keys[k]).slice(0, 2))])
	for k in cmp.extra:
		print("  FAZLA: %s" % k.c_escape())
	get_tree().quit(1 if args.has("--strict") and not cmp.missing.is_empty() else 0)

static func _arg(args: PackedStringArray, name: String, def: String) -> String:
	var i := args.find(name)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else def

# --- Arayüz anahtarları ---
## Anahtar → kaynak yerleri ("dosya:satır").
static func ui_keys() -> Dictionary:
	var out := {}
	for dir in CODE_DIRS:
		for f in list_files(dir, ".gd"):
			_scan_code(f, out)
	for dir in SCENE_DIRS:
		for f in list_files(dir, ".tscn"):
			_scan_scene_ui(f, out)
	return out

static func _scan_code(path: String, out: Dictionary) -> void:
	var text := FileAccess.get_file_as_string(path)
	var call_re := RegEx.create_from_string(CALL_RE)
	var key_re := RegEx.create_from_string(SET_KEY_RE)
	var lit_re := RegEx.create_from_string(LIT_RE)
	var lines := text.split("\n")
	for i in lines.size():
		var line: String = lines[i]
		var code := _strip_comment(line)
		if code.strip_edges().begins_with("#") or code.strip_edges() == "":
			continue
		var where := "%s:%d" % [path.trim_prefix("res://"), i + 1]
		for m in call_re.search_all(code):
			_add(out, unescape(m.get_string(1)), where)
		for m in key_re.search_all(code):
			_add(out, unescape(m.get_string(1)), where)
		if _has_mark(line):
			for m in lit_re.search_all(code):
				if m.get_string(1) == "":  # &"..." StringName kimlikleri metin değil
					_add(out, unescape(m.get_string(2)), where)

## Satır sonundaki `# i18n` işareti (dizge içindeki # sayılmaz).
static func _has_mark(line: String) -> bool:
	var c := _comment_part(line)
	return c.strip_edges() == MARK or c.strip_edges().begins_with(MARK + " ")

static func _strip_comment(line: String) -> String:
	var i := _comment_index(line)
	return line if i < 0 else line.substr(0, i)

static func _comment_part(line: String) -> String:
	var i := _comment_index(line)
	return "" if i < 0 else line.substr(i)

## Dizge dışındaki ilk `#` konumu (yoksa -1).
static func _comment_index(line: String) -> int:
	var in_str := false
	var i := 0
	while i < line.length():
		var ch := line[i]
		if in_str:
			if ch == "\\":
				i += 1
			elif ch == "\"":
				in_str = false
		elif ch == "\"":
			in_str = true
		elif ch == "#":
			return i
		i += 1
	return -1

static func _scan_scene_ui(path: String, out: Dictionary) -> void:
	var ps := load(path) as PackedScene
	if ps == null:
		return
	var st := ps.get_state()
	var where := path.trim_prefix("res://")
	for n in st.get_node_count():
		var type := String(st.get_node_type(n))
		for p in st.get_node_property_count(n):
			var pname := String(st.get_node_property_name(n, p))
			var v: Variant = st.get_node_property_value(n, p)
			if typeof(v) != TYPE_STRING:
				continue
			if UI_NODE_PROPS.has(pname) or (pname == "text" and UI_TEXT_TYPES.has(type)):
				_add(out, v, where)

# --- İçerik anahtarları (Y2) ---
## İçerik karşılaştırması. Askı ve tezgâh adları gibi hem sahnede hem kodda geçenlerin çevirisi arayüz dosyasındadır;
## onlar eksik sayılmaz.
static func compare_content(keys: Dictionary, po: Dictionary) -> Dictionary:
	var cmp := compare(keys, po)
	var ui_po := load_po(UI_PO)
	cmp.missing = (cmp.missing as Array).filter(func(k: String) -> bool: return String(ui_po.get(k, "")) == "")
	return cmp

static func content_keys() -> Dictionary:
	var out := {}
	var seen := {}
	# Yükleme sırası: araştırma ağacı önce (BuildingData ↔ ResearchManager ↔ research_tree.tres döngüsü,
	# binalar önce yüklenirse derleme hatası verir; oyunda da ağaç önce yüklenir).
	for first in PRELOAD_FIRST:
		if ResourceLoader.exists(first):
			load(first)
	for dir in DATA_DIRS:
		for f in list_files(dir, ".tres"):
			if DATA_SKIP.any(func(s: String) -> bool: return f.begins_with(s)):
				continue
			_collect_resource(load(f), f.trim_prefix("res://"), out, seen)
	for dir in SCENE_DIRS:
		for f in list_files(dir, ".tscn"):
			_scan_scene_content(f, out, seen)
	return out

static func _scan_scene_content(path: String, out: Dictionary, seen: Dictionary) -> void:
	var ps := load(path) as PackedScene
	if ps == null:
		return
	var st := ps.get_state()
	var where := path.trim_prefix("res://")
	for n in st.get_node_count():
		for p in st.get_node_property_count(n):
			var pname := String(st.get_node_property_name(n, p))
			var v: Variant = st.get_node_property_value(n, p)
			if typeof(v) == TYPE_STRING and CONTENT_PROPS.has(pname) and pname != "text":
				_add(out, v, where)
			elif v is Resource:
				_collect_resource(v, where, out, seen)
			elif v is Array:
				for e in v:
					if e is Resource:
						_collect_resource(e, where, out, seen)

## Özel kaynağın (betikli Resource) görünen metinlerini toplar; alt kaynaklara iner.
static func _collect_resource(res: Resource, where: String, out: Dictionary, seen: Dictionary) -> void:
	if res == null or seen.has(res) or res.get_script() == null:
		return
	seen[res] = true
	var script_path := String((res.get_script() as Script).resource_path)
	var take_all := CONTENT_ALL_SCRIPTS.any(func(s: String) -> bool: return script_path.ends_with(s))
	var ids: Array = CONTENT_IDS.get(script_path.get_file(), [])
	var src := res.resource_path.trim_prefix("res://") if res.resource_path != "" and not res.resource_path.contains("::") else where
	for p in res.get_property_list():
		if not (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE):
			continue
		var pname := String(p.name)
		var v: Variant = res.get(pname)
		match typeof(v):
			TYPE_STRING:
				if take_all or (CONTENT_PROPS.has(pname) and not ids.has(pname)):
					_add(out, v, src)
			TYPE_PACKED_STRING_ARRAY:
				if pname == "choices":
					for s in v:
						_add(out, s, src)
			TYPE_ARRAY:
				for e in v:
					if e is Dictionary and pname == "lines":
						_add(out, String((e as Dictionary).get("speaker", "")), src)
						_add(out, String((e as Dictionary).get("text", "")), src)
					elif e is Resource:
						_collect_resource(e, src, out, seen)
			TYPE_OBJECT:
				if v is Resource:
					_collect_resource(v, src, out, seen)

# --- Ortak ---
static func _add(out: Dictionary, key: String, where: String) -> void:
	if key.strip_edges() == "":
		return
	if not out.has(key):
		out[key] = []
	if not (out[key] as Array).has(where):
		(out[key] as Array).append(where)

static func list_files(dir: String, ext: String) -> Array[String]:
	var out: Array[String] = []
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for sub in d.get_directories():
		if sub.begins_with("."):
			continue
		out.append_array(list_files(dir.path_join(sub), ext))
	for f in d.get_files():
		var name := f.trim_suffix(".remap")
		if name.ends_with(ext):
			out.append(dir.path_join(name))
	out.sort()
	return out

## GDScript dizge kaçışlarını çözer (\n, \t, \", \\).
static func unescape(s: String) -> String:
	return s.c_unescape()

static func po_escape(s: String) -> String:
	return s.replace("\\", "\\\\").replace("\"", "\\\"").replace("\n", "\\n").replace("\t", "\\t")

## `.pot` yazar (anahtarlar alfabetik; her birinin üstünde kaynak yerleri).
static func write_pot(keys: Dictionary, path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("[i18n] yazılamadı: %s" % path)
		return
	f.store_string("# Son Sınır kaynak metinleri (tools/i18n/extract.gd ile üretildi; elle düzenlemeyin).\n")
	f.store_string("msgid \"\"\nmsgstr \"\"\n\"Content-Type: text/plain; charset=UTF-8\\n\"\n\n")
	var sorted := keys.keys()
	sorted.sort()
	for k in sorted:
		f.store_string("#: %s\n" % " ".join(PackedStringArray(keys[k])))
		f.store_string("msgid \"%s\"\nmsgstr \"\"\n\n" % po_escape(k))
	f.close()

## `.po` okur: msgid → msgstr (başlık hariç). Çok satırlı dizgeleri birleştirir.
static func load_po(path: String) -> Dictionary:
	var out := {}
	if not FileAccess.file_exists(path):
		return out
	var cur_id := ""
	var cur_str := ""
	var field := ""
	var have := false
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var line := raw.strip_edges()
		if line.begins_with("msgid "):
			if have and cur_id != "":
				out[cur_id] = cur_str
			cur_id = _po_str(line.substr(6))
			cur_str = ""
			field = "id"
			have = true
		elif line.begins_with("msgstr "):
			cur_str = _po_str(line.substr(7))
			field = "str"
		elif line.begins_with("\""):
			if field == "id":
				cur_id += _po_str(line)
			elif field == "str":
				cur_str += _po_str(line)
		elif line == "" or line.begins_with("#"):
			field = ""
	if have and cur_id != "":
		out[cur_id] = cur_str
	return out

static func _po_str(s: String) -> String:
	s = s.strip_edges()
	if s.length() >= 2 and s.begins_with("\"") and s.ends_with("\""):
		s = s.substr(1, s.length() - 2)
	return s.c_unescape()

## {missing: [çevirisi olmayan/boş anahtarlar], extra: [.po'da olup kaynakta olmayanlar]}
static func compare(keys: Dictionary, po: Dictionary) -> Dictionary:
	var missing: Array[String] = []
	var extra: Array[String] = []
	for k in keys:
		if String(po.get(k, "")) == "":
			missing.append(k)
	for k in po:
		if not keys.has(k):
			extra.append(k)
	missing.sort()
	extra.sort()
	return {"missing": missing, "extra": extra}

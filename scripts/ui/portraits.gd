class_name Portraits
extends RefCounted
## X1: diyalog portreleri (48x48, Pixelbolt; `assets/ui/portraits/<id>.png`). Konuşan adını portre
## kimliğine eşler; bilinmeyen ad → `genel`. Ad karşılaştırması büyük/küçük harf ve baştaki unvanlardan
## bağımsızdır ("Usta Kemal", "Dr. Leyla", "Yüzbaşı Erdem" de eşleşir).

const DIR := "res://assets/ui/portraits/"
const GENERIC := &"genel"
## Konuşan adı (küçük harf) → portre kimliği.
const MAP := {
	"lider": &"lider",
	"sen": &"lider",
	"oyuncu": &"lider",
	"ece": &"ece",
	"kemal": &"kemal",
	"usta kemal": &"kemal",
	"leyla": &"leyla",
	"dr. leyla": &"leyla",
	"dr. leyla kaya": &"leyla",
	"leyla kaya": &"leyla",
	"leyla'nın notları": &"leyla_notlari",
	"leyla'nın notlari": &"leyla_notlari",
	"selim": &"selim",
	"erdem": &"erdem",
	"yüzbaşı erdem": &"erdem",
	"murat erdem": &"erdem",
	"yüzbaşı murat erdem": &"erdem",
	"telsiz": &"telsiz",
	"radyo": &"telsiz",
	"yayın": &"telsiz",
}

static var _cache: Dictionary = {}

## Konuşan adı → portre kimliği. Boş ad (anlatıcı) için &"".
static func id_for(speaker: String) -> StringName:
	var key := speaker.strip_edges().to_lower()
	if key == "":
		return &""
	if MAP.has(key):
		return MAP[key]
	# "Telsiz (Erdem)" gibi biçimler: ilk sözcük/parantez öncesi
	var base := key.split("(")[0].strip_edges()
	if MAP.has(base):
		return MAP[base]
	return GENERIC

static func texture_for(speaker: String) -> Texture2D:
	var id := id_for(speaker)
	return texture(id) if id != &"" else null

static func texture(id: StringName) -> Texture2D:
	if _cache.has(id):
		return _cache[id]
	var path := "%s%s.png" % [DIR, id]
	var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
	_cache[id] = tex
	return tex

extends Node
## Y2 içerik çevirisi: data/ metinlerinin locale/en_content.po kapsamı ve tutarlılığı.

const PO_PATH := "res://locale/en_content.po"
const EXTRACT := preload("res://tools/i18n/content_extract.gd")

## Çevrilmeyen özel adlar: Türkçede geçiyorsa İngilizcede aynen geçmeli (MIMARI, KARARLAR 52).
const PROPER_NAMES: PackedStringArray = [
	"Son Sınır", "SON SINIR", "SINIR-7", "Denek 0", "DENEK 0",
	"Ece", "Kemal", "Leyla", "Selim", "Erdem", "Atlas", "ATLAS",
	"Brute", "Runner", "Spitter", "Walker",
]
## Özel adların çevrilmiş hâlleri İngilizcede görünmemeli.
const FORBIDDEN_EN: PackedStringArray = [
	"Last Frontier", "Final Frontier", "Last Border", "Subject 0", "Subject Zero", "BORDER-7", "Leyla's notes:",
]
## Sözlük (locale/SOZLUK.md ✔): [Türkçe düzenli ifade (büyük/küçük harf duyarlı), İngilizce (duyarsız)].
const GLOSSARY: Array = [
	["Lider", "leader"],
	["Usta", "master"],
	["[Yy]üzbaşı", "captain"],
	["Leyla'nın Notları", "leyla's notes"],
	["[Kk]asaba", "town"],
	["[Oo]rman", "forest"],
	["[Aa]skerî", "military"],
	["[Hh]astane", "hospital"],
	["Sanayi", "industrial"],
	["Yer Altı", "underground"],
	["Şehir Merkezi", "city center"],
	["Son Sığınak", "last refuge"],
	["[Kk]ontrol [Nn]oktası", "checkpoint"],
	["[Dd]uvar", "wall"],
	["[Gg]özetleme [Kk]ules", "watchtower"],
	["(?<!abrika )[Dd]epo(?!daki)", "depot"],  # fabrika deposu → warehouse
	["[Aa]raştırma [Mm]asası", "research desk"],
	["[Yy]erleşim", "settlement"],
	["[Tt]edavi", "cure|treatment"],
	["[Pp]rototip|PROTOTİP", "prototype"],
	["sürü(?!c)|Sürü", "horde"],
	["tükürenler", "spitter"],
	["[Tt]elsiz", "radio"],
	["[Yy]ayın", "broadcast"],
	["[Vv]erici", "transmitter"],
	["hışırtı", "static"],
	["[Aa]nahtar kart", "keycard"],
	["[Jj]eneratör", "generator"],
	["[Bb]arikat", "barricade"],
	["[Ee]nkaz", "debris"],
	["[Kk]öprü", "bridge"],
	["[Kk]arantina", "quarantine"],
	["[Ll]aboratuvar", "lab"],
	["[Bb]elge", "document"],
	["[Gg]ünlü", "diary"],
	["[Ee]czacı", "pharmacist"],
]
## Biçim yer tutucuları (Godot String %): %s, %d, %5.1f ... Yüzde metni ("%30 hızlı", "30% faster") eşleşmez.
const PLACEHOLDER_RE := "%[-+0-9.]*[sdixXfcv]"

var failures := 0


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)


func run() -> int:
	var t := load(PO_PATH) as Translation
	check(t != null, "en_content.po yüklenip Translation oluyor")
	if t == null:
		return failures
	check(t.locale.begins_with("en"), "po dili en (%s)" % t.locale)

	var entries: Dictionary = EXTRACT.collect()
	check(entries.size() >= 300, "veriden yeterli metin çıkarıldı (%d)" % entries.size())

	# Kapsam: her görünen metnin boş olmayan çevirisi var.
	var missing := 0
	for k in entries:
		if t.get_message(k).strip_edges() == "":
			missing += 1
			if missing <= 10:
				printerr("  çevirisi yok: ", String(k).left(80), " ← ", entries[k][0])
	check(missing == 0, "data/ metinlerinin hepsi çevrili (eksik %d)" % missing)

	# Fazla anahtar yok (veride artık olmayan eski metinler temizlenir).
	var extra := 0
	for k in t.get_message_list():
		if k != "" and not entries.has(k):
			extra += 1
			printerr("  fazla anahtar: ", String(k).left(80))
	check(extra == 0, "en_content.po'da veride olmayan anahtar yok (fazla %d)" % extra)

	# Godot'un okuduğu ile çıkarma betiğinin okuyucusu aynı sonucu veriyor (kaçışlar doğru).
	var parsed: Dictionary = EXTRACT.parse_po(ProjectSettings.globalize_path(PO_PATH))
	check(parsed.size() == t.get_message_count(), "po okuyucuları aynı sayıda anahtar görüyor (%d / %d)" % [parsed.size(), t.get_message_count()])

	var re_ph := RegEx.create_from_string(PLACEHOLDER_RE)
	var glossary := []
	for g in GLOSSARY:
		glossary.append([RegEx.create_from_string(g[0]), RegEx.create_from_string("(?i)" + g[1]), g[0], g[1]])
	for k in entries:
		var src: String = k
		var en: String = t.get_message(k)
		if en == "":
			continue
		# Yer tutucular aynı (sıra dahil).
		check(_placeholders(re_ph, src) == _placeholders(re_ph, en), "yer tutucular eşleşiyor: %s" % src.left(60))
		# Paragraf/satır ayırıcıları korunmuş.
		check(src.count("\n") == en.count("\n"), "satır sonu sayısı aynı: %s" % src.left(60))
		# Özel adlar.
		for name in PROPER_NAMES:
			if src.contains(name):
				check(en.contains(name), "özel ad korunmuş (%s): %s" % [name, en.left(60)])
		for bad in FORBIDDEN_EN:
			check(not en.contains(bad), "özel ad çevrilmemiş (%s): %s" % [bad, en.left(60)])
		# Sözlük tutarlılığı.
		for g in glossary:
			if (g[0] as RegEx).search(src) != null:
				check((g[1] as RegEx).search(en) != null, "sözlük '%s' → '%s': %s" % [g[2], g[3], en.left(70)])

	# Örnek anahtarlar doğrudan ve TranslationServer üzerinden.
	check(t.get_message("Hastane") == "Hospital", "örnek: Hastane → Hospital")
	check(t.get_message("Leyla'nın Notları") == "Leyla's Notes", "örnek: Leyla'nın Notları")
	check(t.get_message("Son Sınır") == "Son Sınır", "örnek: oyun adı çevrilmez")
	var old_lang: String = Settings.language
	TranslationServer.set_locale("en")
	check(tr("Son Sığınak") == "Last Refuge", "TranslationServer: Son Sığınak → Last Refuge")
	check(tr("Yeni Şafak") == "New Dawn", "TranslationServer: final başlığı")
	var epi := load("res://data/story/epilogue.tres") as EpilogueData
	if epi != null:
		var line := tr(epi.rescued_few) % 3
		check(line.begins_with("There were 3 "), "kalıp anahtar biçimleniyor: %s" % line)
	TranslationServer.set_locale("tr")
	check(tr("Son Sığınak") == "Son Sığınak", "Türkçede kaynak metin")
	Settings.language = old_lang
	Settings._apply_language()
	return failures


func _placeholders(re: RegEx, s: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for m in re.search_all(s):
		out.append(m.get_string())
	return out

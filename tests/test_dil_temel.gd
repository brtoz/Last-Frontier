extends Node
## Aşama 8 yerelleştirme temeli (koordinatör): Settings.language ve .po yükleme.

var failures := 0

func check(cond: bool, msg: String) -> void:
	if not cond:
		failures += 1
		printerr("BAŞARISIZ: ", msg)

func run() -> int:
	var old_path: String = Settings.path
	var old_lang: String = Settings.language
	Settings.path = "user://test_dil_settings.cfg"
	Settings.language = ""
	Settings._apply_language()
	check(Settings.language == "tr" and TranslationServer.get_locale().begins_with("tr"), "ilk açılışta dil, cihaz ne olursa olsun Türkçe (cihaz: %s)" % OS.get_locale_language())
	Settings.set_language("en")
	check(TranslationServer.get_locale().begins_with("en"), "locale en")
	check(tr("Yeni Oyun") == "New Game", "en_ui.po yüklendi")
	check(tr("Çevrilmemiş örnek metin") == "Çevrilmemiş örnek metin", "çevirisi olmayan metin kaynakta kalır")
	Settings.set_language("tr")
	check(tr("Yeni Oyun") == "Yeni Oyun", "tr kaynak dil (fallback en değil)")
	Settings.set_language("xx")
	check(Settings.language == "en", "bilinmeyen dil → en")
	Settings.set_language("tr")
	Settings.language = ""
	Settings._load_from_file()
	check(Settings.language == "tr", "dil dosyadan okunur")
	DirAccess.remove_absolute(Settings.path)
	Settings.path = old_path
	Settings.language = old_lang
	Settings._apply_language()
	return failures

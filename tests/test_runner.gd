extends Node
## tests/ klasöründeki tüm test_*.gd dosyalarını (bu dosya hariç) çalıştırır.
## Her test dosyası `func run() -> int` (başarısız kontrol sayısı) içermelidir.

func _ready() -> void:
	# Y1: testler kaynak dilde (Türkçe) çalışır; cihaz/ortam dili İngilizce olsa da beklenen metinler
	# Türkçe kalır. Ayar dosyasına yazılmaz. İngilizce denetimleri test_dil_* kendisi açıp kapatır.
	Settings.language = "tr"
	TranslationServer.set_locale("tr")
	# Autoload'ların kare sonuna ertelenmiş ilk sinyalleri (ör. 1. günün `day_started`'ı) testten önce işlensin:
	# yoksa hangi dosya önce koşarsa ilk beklediği karede onları alır (tek başına koşan test_hikaye'nin gece planı silinirdi).
	await get_tree().process_frame
	var total := 0
	var dir := DirAccess.open("res://tests")
	for file in dir.get_files():
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_runner.gd":
			continue
		var script := load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			# Yüklenemeyen (sözdizimi hatalı) test dosyası: beklemeden başarısız say.
			print("%s: YÜKLENEMEDİ" % file)
			total += 1
			continue
		var node: Node = script.new()
		add_child(node)
		var failed: int = await node.run()
		print("%s: %s" % [file, "TEMİZ" if failed == 0 else "%d BAŞARISIZ" % failed])
		total += failed
		node.queue_free()
		await get_tree().process_frame  # silinen testin birlikleri sıradakinin gruplarında kalmasın
	print("TOPLAM: %s" % ("TEMİZ" if total == 0 else "%d BAŞARISIZ" % total))
	get_tree().quit(1 if total > 0 else 0)

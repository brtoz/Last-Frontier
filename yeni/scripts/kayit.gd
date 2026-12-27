class_name Kayit
## Tek kayıt dosyası. Önce geçici dosyaya yazılır ki yarım kalan yazma eski kaydı bozmasın.

static var yol := "user://kayit.json"


static func var_mi() -> bool:
	return not oku().is_empty()


static func yaz(d: Dictionary) -> void:
	var f := FileAccess.open(yol + ".yeni", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d, "", false, true))
	f.close()
	DirAccess.rename_absolute(yol + ".yeni", yol)


static func oku() -> Dictionary:
	if not FileAccess.file_exists(yol):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(yol))
	return d if d is Dictionary and d.get("surum") == 1.0 else {}


static func sil() -> void:
	if FileAccess.file_exists(yol):
		DirAccess.remove_absolute(yol)

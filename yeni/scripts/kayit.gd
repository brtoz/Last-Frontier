class_name Kayit
## Tek kayıt dosyası. Önce geçici dosyaya yazılır ki yarım kalan yazma eski kaydı bozmasın.

## 1: 2.0.0 denemesi (3 günlük dilim, bölge alanı yok). 2: bölge, baskın ve araç; yola çıkınca `giris` (sonraki bölgeye giriş durumu).
## 3: yoldaşlar, öğrenilen yapılar, yaralılar, akü. Eski kayıtlarda bunlar yoktur, boş sayılır.
const SURUM := 3
const SURUMLER: Array[float] = [1.0, 2.0, 3.0]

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
	return d if d is Dictionary and d.get("surum") in SURUMLER else {}


static func sil() -> void:
	if FileAccess.file_exists(yol):
		DirAccess.remove_absolute(yol)

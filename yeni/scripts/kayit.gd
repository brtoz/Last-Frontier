class_name Kayit
## Tek kayıt dosyası ve yanında yedeği (`.varis`): kaybedenin döneceği an, yani bölgeye varış ya da sonraki dönüş anı (`Oyun.donus`).
## Önce geçici dosyaya yazılır ki yarım kalan yazma eskisini bozmasın; ana kayıt okunamazsa yedek onun yerine geçer.

## 1: 2.0.0 denemesi (3 günlük dilim, bölge alanı yok). 2: bölge, baskın ve araç; yola çıkınca `giris` (sonraki bölgeye giriş durumu).
## 3: yoldaşlar, öğrenilen yapılar, yaralılar, akü. Eski kayıtlarda bunlar yoktur, boş sayılır.
## 2.2.0'dan sonra ara kayıtta `varis` de vardır; olmayanınkini `Oyun` kestirir. 2.5.0'dan sonra `donus` da vardır.
const SURUM := 3
const SURUMLER: Array[float] = [1.0, 2.0, 3.0]

static var yol := "user://kayit.json"


static func var_mi() -> bool:
	return not oku().is_empty()


static func yaz(d: Dictionary) -> void:
	_yaz(yol, d)


## Bölgeye varış durumu `{surum, bolge, giris}` ya da dönüş anının tam kaydı (`Oyun.yedek_durumu`). Ana kayıtla birlikte yazılır.
static func varis_yaz(d: Dictionary) -> void:
	_yaz(varis_yolu(), d)


static func varis_yolu() -> String:
	return yol + ".varis"


## 2.5.0 son seçimin hemen öncesini ayrı dosyada tutardı; artık ana kayıttadır (`donus`).
static func secim_oku() -> Dictionary:
	return _oku(yol + ".secim")


static func oku() -> Dictionary:
	for y: String in [yol, varis_yolu()]:
		var d := _oku(y)
		if not d.is_empty():
			return d
	return {}


static func sil() -> void:
	for y: String in [yol, varis_yolu(), yol + ".secim"]:
		if FileAccess.file_exists(y):
			DirAccess.remove_absolute(y)


static func _yaz(y: String, d: Dictionary) -> void:
	var f := FileAccess.open(y + ".yeni", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d, "", false, true))
	f.flush()
	var tamam := f.get_error() == OK
	f.close()
	if tamam:
		DirAccess.rename_absolute(y + ".yeni", y)


## Okunamayan, yarım kalmış ya da tanınmayan dosya yok sayılır.
static func _oku(y: String) -> Dictionary:
	if not FileAccess.file_exists(y):
		return {}
	var j := JSON.new()                                     # `parse_string` bozuk dosyada hata satırı basar
	if j.parse(FileAccess.get_file_as_string(y)) != OK or not j.data is Dictionary:
		return {}
	return j.data if gecerli(j.data) else {}


static func gecerli(d: Dictionary) -> bool:
	if d.get("surum", 0.0) not in SURUMLER:
		return false
	if d.has("giris"):
		return d.giris is Dictionary
	return d.get("yapilar") is Dictionary and d.get("kisiler") is Array and d.get("lider") is Dictionary

class_name Pano
extends IsYeri
## Sona giden yoldaki pano: lider öder, aracın ustası (`Bolge.usta`) yürüyüp takar. Takılınca yanındaki eşya ışığa kavuşur.

var sira := 0
var takili := false
var odeme: Odeme
var _cizim: Sprite2D
var _esya: Sprite2D
var _isik: Sprite2D
## İlk panonun masasında dönen makaralar.
var _bobin: Array[Sprite2D] = []


func kur(o: Oyun, i: int) -> void:
	oyun = o
	sira = i
	kimlik = StringName("SG%d" % (i + 1))
	position.x = o.B.pano[i]
	z_index = -5
	var yan := signf(position.x)
	_esya = Resim.dur(o.B.pano_cizim[i], 2)
	_esya.position = Vector2(roundf(yan * (22.0 + _esya.texture.get_width() * 0.25)), 2)
	add_child(_esya)
	_cizim = Resim.dur("dunya/yer_pano", 2)
	_cizim.position.y = 2
	add_child(_cizim)
	_isik = o.manzara.lamba(_esya, Vector2(0, -30), 58, Color("ffe0a0") if i < 2 else Color("bfe8e0"), 0.9 if i < 2 else 0.55)
	o.manzara.hep_yak(_isik)
	if o.B.pano_cizim[i].ends_with("makara"):
		for x: float in [-8.0, 8.0]:
			var b := Resim.dur("dunya/yer_bobin", 4)
			b.offset.y = 0.0
			b.position = Vector2(x, -38)
			_esya.add_child(b)
			_bobin.append(b)
	odeme = Odeme.yap(kimlik, o.B.bedel[kimlik], -76, _acik, _odendi)
	odeme.z_as_relative = false
	add_child(odeme)
	tazele()


## Sırayla ödenir; vaktinden önce ve küçük karargâhla ödenmez.
func _acik() -> bool:
	return not takili and kalan <= 0.0 and not oyun.gece and oyun.gun >= oyun.B.pano_gunu[sira] and oyun.seviye(&"K") >= 2 \
		and (sira == 0 or oyun.tesis.panolar[sira - 1].takili)


func _odendi() -> void:
	kalan = oyun.B.is_yuku[kimlik]
	oyun.olay.emit(&"odendi", kimlik)


## Son panonun eşyası gece boyunca dolan akülerle, ertesi sabah aydınlanır.
func yanar() -> bool:
	return takili and (sira < oyun.tesis.panolar.size() - 1 or oyun.tesis.secim_acik())


func bitir(_kisi: Kisi) -> void:
	takili = true
	oyun.ses.cal(&"build_done", position.x)
	oyun.ses.cal(&"parca", position.x)
	oyun.kirinti(position + Vector2(0, -30), [Color("ffe9a0"), Color("e08f42")], 9, 90.0)
	oyun.tesis.takildi()
	tazele()
	oyun.olay.emit(&"bitti", kimlik)


func tazele() -> void:
	_cizim.frame = int(takili)
	var y := oyun.tesis != null and yanar()
	_esya.frame = int(y)
	oyun.manzara.lamba_gucu(_isik, (0.9 if sira < 2 else 0.5) if y else 0.0)
	if y:
		oyun.manzara.isiksiz(_esya)


func _process(_dt: float) -> void:
	for b in _bobin:
		b.frame = int(oyun.gecen * 8.0) % 4 if _esya.frame == 1 else 0
		b.modulate = Color.WHITE if _esya.frame == 1 else Color(0.55, 0.55, 0.55)

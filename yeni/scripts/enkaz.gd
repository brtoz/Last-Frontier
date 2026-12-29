class_name Enkaz
extends IsYeri
## Terk edilmiş araç: bir katmanı ödenir, çekiçli söker, hurda çekiçlinin cebine girer.

var katman := 0
var tam := 0
var odeme: Odeme
var _cizim: Sprite2D


func kur(o: Oyun, x: float, kac: int, cizim: String) -> void:
	oyun = o
	kimlik = &"enkaz"
	position.x = x
	katman = kac
	tam = kac
	z_index = -4
	_cizim = Resim.dur(cizim, 3)
	_cizim.position.y = 2
	add_child(_cizim)
	odeme = Odeme.yap(&"enkaz", o.B.bedel[&"enkaz"], -62, _acik, _odendi)
	odeme.z_as_relative = false
	add_child(odeme)
	tazele()


func _acik() -> bool:
	return katman > 0 and not (oyun.usta_kapali() and position.x * signf(oyun.B.arac_x) > absf(oyun.B.arac_x)) and kalan <= 0.0 and not oyun.gece and oyun.rol_var(Kisi.CEKIC)


func _odendi() -> void:
	kalan = oyun.B.is_yuku[&"enkaz"]
	oyun.olay.emit(&"odendi", &"enkaz")


func bitir(kisi: Kisi) -> void:
	katman -= 1
	kisi.cep += oyun.A.enkaz_verir
	oyun.ses.cal(&"cache_open", global_position.x, 0.8)
	oyun.toz(position.x)
	oyun.kirinti(Vector2(position.x, -24), [Color("b3602f"), Color("8c8c7e")], 14, 90.0)
	oyun.olay.emit(&"sokuldu", &"enkaz")
	tazele()


func tazele() -> void:
	_cizim.frame = 0 if katman == tam else (1 if katman > 0 else 2)

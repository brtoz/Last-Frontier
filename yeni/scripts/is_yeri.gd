class_name IsYeri
extends Node2D
## Üstünde çalışılabilen yer (yapı ya da enkaz).

var oyun: Oyun
var kimlik: StringName
## Kalan iş, kişi-saniye; 0 ise bitmiş ya da ödenmemiş.
var kalan := 0.0


func is_var() -> bool:
	return kalan > 0.0


## İşin yapıldığı yer; çalışanlar iki yanında durur.
func is_x() -> float:
	return position.x


## Çekiç indi (yalnız görünüş).
func vuruldu() -> void:
	pass


## Eli boş köylü de yapabilir mi.
func elle_olur() -> bool:
	return false


func calis(is_miktari: float, _kisi: Kisi) -> void:
	kalan = maxf(0.0, kalan - is_miktari)
	if kalan <= 0.0:
		bitir(_kisi)


func bitir(_kisi: Kisi) -> void:
	pass

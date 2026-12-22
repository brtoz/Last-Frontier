class_name GatherConfig
extends Resource
## Köylülerin toplaması ve yığınların yenilenmesi (Aşama 1a). Dosya: data/economy/gather.tres. Değerler tahmindir.

## Köylünün toplayabildiği ve sabah yenilenen kaynaklar. Öbürleri (ilaç, yakıt, mermi) sonludur, yalnız oyuncu alır.
@export var types: Array[StringName] = [Const.RES_WOOD, Const.RES_METAL, Const.RES_FOOD]
## Köylünün bir seferde taşıdığı miktar.
@export var carry_amount := 3
## Bir yükü hazırlama süresi (işçi saniyesi).
@export var gather_time := 3.0
## Aynı yığında aynı anda çalışabilecek köylü sayısı.
@export var max_gatherers := 2
## Her gün doğumunda yığının tam miktarının bu kadarı geri gelir (dolunca durur).
@export_range(0.0, 1.0) var refill_ratio := 0.5
## Köylülerin menzilindeki yığınlar gün içinde de her `regrow_sec` saniyede bu oranda dolar (iş bitmesin).
@export var regrow_sec := 45.0
@export_range(0.0, 1.0) var regrow_ratio := 0.25
## Kalabalık yerleşimde iki dolum da nüfusla büyür: katsayı nüfus / `refill_ref_population`, 1 ile
## `refill_max_factor` arasında.
@export var refill_ref_population := 3
@export var refill_max_factor := 2.0
## Köylü yerleşim sınırının (`SettlementBounds`) en çok bu kadar dışındaki yığına gider (px).
@export var max_outside := 200.0
## Geceye bu kadar (sn) kala sınırın dışındaki yığına gidilmez.
@export var last_trip_sec := 20.0
## Yığının bu kadar yakınında zombi varken gidilmez (px).
@export var danger_radius := 200.0

## Yenilenmenin nüfus katsayısı.
func refill_factor(population: int) -> float:
	return clampf(float(population) / float(maxi(refill_ref_population, 1)), 1.0, maxf(refill_max_factor, 1.0))

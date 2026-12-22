class_name EconomyConfig
extends Resource
## Ekonomi denge verisi (GDD 7, 21: değerler tahmindir). Dosya: data/economy/economy.tres

## Depo yokken kaynak başına kapasite. Listede olmayan kaynak sınırsızdır.
@export var base_capacity: Dictionary = {
	Const.RES_WOOD: 100,
	Const.RES_METAL: 50,
	Const.RES_FOOD: 50,
	Const.RES_AMMO: 60,
	Const.RES_MEDICINE: 15,
	Const.RES_FUEL: 15,
}
## Her tamamlanmış Depo'nun kaynak başına eklediği kapasite.
@export var capacity_per_storage: Dictionary = {
	Const.RES_WOOD: 40,
	Const.RES_METAL: 25,
	Const.RES_FOOD: 25,
	Const.RES_AMMO: 50,
	Const.RES_MEDICINE: 10,
	Const.RES_FUEL: 10,
}
## Gün doğumunda kişi başı harcanan yiyecek (KARARLAR #19).
@export var food_per_person := 1

## `storages` adet depo varken kapasite; -1 sınırsız.
func capacity_for(type: StringName, storages: int) -> int:
	if not base_capacity.has(type):
		return -1
	return int(base_capacity[type]) + int(capacity_per_storage.get(type, 0)) * maxi(storages, 0)

## Depo katkısı kesirli olabilir (depo seviyeleri, N) ve teknoloji çarpanı uygulanır; -1 sınırsız.
## storage_units: depoların toplam katkısı (Storage.total_capacity_units), mult: TechManager "storage_capacity".
func capacity_for_units(type: StringName, storage_units: float, mult := 1.0) -> int:
	if not base_capacity.has(type):
		return -1
	return roundi((float(base_capacity[type]) + float(capacity_per_storage.get(type, 0)) * maxf(storage_units, 0.0)) * mult)

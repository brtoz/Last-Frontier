class_name WallStakesConfig
extends Resource
## Duvardaki küçük harcamaların denge değerleri: kazık (KARARLAR 97) ve büyük onarım (110). Dosya: `data/settlement/wall_stakes.tres`.

## Bir sıra kazığın bedeli.
@export var cost: Dictionary = {}
## Her sıranın açıldığı gün saati (sn); eleman sayısı en çok sıra sayısıdır. Gün ilerledikçe bir sıra daha
## çakılır, sonuncusu akşam hazırlığıdır.
@export var row_from_sec: Array[float] = [0.0]
## Bir sıranın dayandığı vuruş; her vuruşta vuran zombi `damage` hasar alır.
@export var hits_per_row := 4
@export var damage := 5.0
## İlk günün sıra saatleri: yiyecek önce kamptakiler içindir, kazık öğleden sonra açılır. Boş: ilk gün kazık yok.
@export var first_day_row_from_sec: Array[float] = []
## Kazık yalnız bu kadar (px) yakından vuranı yaralar (tükürücünün asidi kazığı harcamaz).
@export var reach := 60.0
## Canı bu oranın altına düşen duvarın onarımı duvarın üstünde bedeliyle onay ister (`RepairManager`); üstündekini
## köylüler kendiliğinden onarır.
@export_range(0.0, 1.0) var big_repair_below := 0.5

## O günün sıra saatleri.
func rows_for(day: int) -> Array[float]:
	return first_day_row_from_sec if day <= 1 else row_from_sec

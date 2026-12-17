class_name RegionPickups
extends Node2D
## Bölgenin `Pickups` kapsayıcısı. Açılışta içindeki toplanabilir kaynakların miktarını bölgenin
## kaynak çarpanıyla (RegionData.resource_multiplier) ölçekler: uzak bölgeler daha bol (GDD 3.4).

## Çarpan uygulandı mı (iki kez uygulanmasın).
var applied_multiplier := 1.0

func _ready() -> void:
	var region := get_parent() as Region
	if region == null:
		return
	var data := RegionData.for_id(region.id)
	if data == null:
		return
	applied_multiplier = data.resource_multiplier
	if is_equal_approx(applied_multiplier, 1.0):
		return
	for c in get_children():
		var p := c as ResourcePickup
		if p:
			p.amount = maxi(1, roundi(float(p.amount) * applied_multiplier))

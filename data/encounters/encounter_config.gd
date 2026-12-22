class_name EncounterConfig
extends Resource
## Gündüz karşılaşmalarının denge değerleri (GDD 3.4; GDD 21: değerler tahmindir).
## Dosya: data/encounters/encounters.tres. Dizilerin indeksi `RegionData.danger_level` (0-5).

## Tehlike seviyesine göre grup boyutu. 0: karşılaşma yok.
@export var group_size: Array[int] = [0, 2, 3, 4, 5, 6]
## `EncounterPoint.gentle_first` işaretli noktada, nokta ilk kez temizlenene kadar grubun en çok boyu.
@export var gentle_first_size := 1
## Tehlike seviyesine göre grubun Runner oranı (0-1).
@export var runner_ratio: Array[float] = [0.0, 0.0, 0.25, 0.35, 0.45, 0.5]
## Tehlike seviyesine göre grubun Brute ve Spitter oranları (O: tehlike 3+ bölgeler). Runner'dan artan
## yerden alınır (Runner önce, sonra Brute, sonra Spitter, kalanı Walker).
@export var brute_ratio: Array[float] = [0.0, 0.0, 0.0, 0.25, 0.3, 0.3]
@export var spitter_ratio: Array[float] = [0.0, 0.0, 0.0, 0.25, 0.25, 0.3]
## Temizlenen nokta kaç gün sonra yeniden dolar.
@export var respawn_days := 3
## Grup üyeleri noktanın bu kadar çevresinde dolaşır (px).
@export var wander_radius := 40.0
## Oyuncu/birlik bu yatay mesafeye girince saldırır (px).
@export var aggro_range := 110.0
## Kovalarken noktadan en fazla bu kadar uzaklaşır (px).
@export var leash_range := 200.0
## Hedefi kaybettikten kaç sn sonra noktaya döner.
@export var return_delay := 4.0
## Ödül miktarı = (reward_base + reward_per_danger * tehlike) * bölge kaynak çarpanı (en az 1).
@export var reward_base := 2
@export var reward_per_danger := 1

func size_for_danger(danger: int) -> int:
	return group_size[clampi(danger, 0, group_size.size() - 1)] if not group_size.is_empty() else 0

func runner_count_for_danger(danger: int) -> int:
	if runner_ratio.is_empty():
		return 0
	var ratio := runner_ratio[clampi(danger, 0, runner_ratio.size() - 1)]
	return mini(roundi(float(size_for_danger(danger)) * ratio), size_for_danger(danger))

func brute_count_for_danger(danger: int) -> int:
	var size := size_for_danger(danger)
	var left := size - runner_count_for_danger(danger)
	return mini(roundi(float(size) * _ratio_at(brute_ratio, danger)), left)

func spitter_count_for_danger(danger: int) -> int:
	var size := size_for_danger(danger)
	var left := size - runner_count_for_danger(danger) - brute_count_for_danger(danger)
	return mini(roundi(float(size) * _ratio_at(spitter_ratio, danger)), left)

func _ratio_at(arr: Array[float], danger: int) -> float:
	return arr[clampi(danger, 0, arr.size() - 1)] if not arr.is_empty() else 0.0

func reward_amount(danger: int, multiplier: float) -> int:
	return maxi(1, roundi(float(reward_base + reward_per_danger * danger) * multiplier))

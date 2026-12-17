class_name EncounterConfig
extends Resource
## Gündüz karşılaşmalarının denge değerleri (GDD 3.4; GDD 21: değerler tahmindir).
## Dosya: data/encounters/encounters.tres. Dizilerin indeksi `RegionData.danger_level` (0-5).

## Tehlike seviyesine göre grup boyutu. 0: karşılaşma yok.
@export var group_size: Array[int] = [0, 2, 3, 4, 5, 6]
## Tehlike seviyesine göre grubun Runner oranı (0-1).
@export var runner_ratio: Array[float] = [0.0, 0.0, 0.25, 0.35, 0.45, 0.5]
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

func reward_amount(danger: int, multiplier: float) -> int:
	return maxi(1, roundi(float(reward_base + reward_per_danger * danger) * multiplier))

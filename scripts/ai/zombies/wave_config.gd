class_name WaveConfig
extends Resource
## Gece dalgası ayarları (GDD 4.2, 4.3). Örnek: data/zombies/wave_config.tres.
## Zorluk zombi SAYISI ve Runner ORANI ile artar; zombi canı artırılmaz (GDD 4.3).

## Gün 1'deki zombi sayısı.
@export var base_count := 4
## Her yeni günde eklenen zombi sayısı.
@export var count_per_day := 2.0
@export var max_count := 40
## Runner'ların ilk görüldüğü gün.
@export var runner_start_day := 2
## runner_start_day'deki Runner oranı (0..1).
@export var runner_ratio_base := 0.15
## Sonraki her günde eklenen oran.
@export var runner_ratio_per_day := 0.05
@export var runner_ratio_max := 0.5
## Doğumların yayıldığı süre, gece süresinin oranı olarak (0..1).
@export_range(0.05, 1.0) var spawn_window_fraction := 0.3
@export var walker_stats: ZombieStats
@export var runner_stats: ZombieStats

func wave_size(day: int) -> int:
	return clampi(base_count + int(floor(count_per_day * float(maxi(day, 1) - 1))), 1, max_count)

func runner_ratio(day: int) -> float:
	if day < runner_start_day:
		return 0.0
	return minf(runner_ratio_base + runner_ratio_per_day * float(day - runner_start_day), runner_ratio_max)

func runner_count(day: int) -> int:
	return int(round(float(wave_size(day)) * runner_ratio(day)))

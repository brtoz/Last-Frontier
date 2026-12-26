class_name WaveConfig
extends Resource
## Gece dalgası ayarları (GDD 4.2, 4.3). Örnek: data/zombies/wave_config.tres.
## Zorluk zombi SAYISI, TÜR KARIŞIMI, İKİ YÖNDEN GELİŞ ORANI ve GRUP SAYISI ile artar; zombi canı
## artırılmaz (GDD 4.3). Gün (`DayNightManager.day`) ve hikâye bölümü (`StoryState.chapter`) birlikte etkiler.

## Gün 1'deki zombi sayısı.
@export var base_count := 4
## Her yeni günde eklenen zombi sayısı.
@export var count_per_day := 2.0
## `late_start_day`'den sonraki her gün için ek artış (8. günden sonra baskı artar).
@export var late_start_day := 8
@export var count_per_day_late := 2.0
## Hikâye bölümü başına eklenen zombi.
@export var count_per_chapter := 1.0
@export var max_count := 60
## Runner'ların ilk görüldüğü gün.
@export var runner_start_day := 2
## runner_start_day'deki Runner oranı (0..1).
@export var runner_ratio_base := 0.15
## Sonraki her günde eklenen oran.
@export var runner_ratio_per_day := 0.05
@export var runner_ratio_max := 0.5
## Brute: bu günden (ya da bu bölümden) itibaren görülür. HIKAYE bölüm 3: 5. gece ilk Brute.
@export var brute_start_day := 5
@export var brute_start_chapter := 3
@export var brute_ratio_base := 0.08
@export var brute_ratio_per_day := 0.015
@export var brute_ratio_per_chapter := 0.01
## Olağan ve büyük gecelerin üst sınırı (kullanıcı kararı, KARARLAR 121). Final buna bakmaz: `final_brute_ratio`.
@export var brute_ratio_max := 0.18
## Spitter: bu günden ya da bu bölümden itibaren.
@export var spitter_start_day := 8
@export var spitter_start_chapter := 5
@export var spitter_ratio_base := 0.08
@export var spitter_ratio_per_day := 0.015
@export var spitter_ratio_per_chapter := 0.01
@export var spitter_ratio_max := 0.22
## Dalganın zıt (ikinci) yönden gelen payı: base + gün + bölüm, en çok `side_ratio_max` (0.5 = eşit).
@export var side_ratio_base := 0.3
@export var side_ratio_per_day := 0.03
@export var side_ratio_per_chapter := 0.02
@export var side_ratio_max := 0.5
## Dalganın iki yandan birden gelmeye başladığı gün; öncesinde (ilk gece) hepsi tek yandan gelir.
@export var two_sided_from_day := 2
## Dalga içindeki grup sayısı: 1 + gün / group_every_days (en çok max_groups). Gruplar arasında ara verilir.
@export var group_every_days := 4
@export var max_groups := 4
## Doğumların yayıldığı süre, gece süresinin oranı olarak (0..1).
@export_range(0.05, 1.0) var spawn_window_fraction := 0.3
## Zombilerin doğduğu yer: yerleşim sınırının (`SettlementBounds`) bu kadar ötesi (px, ekran dışı).
@export var spawn_distance := 600.0
## Oyuncu duvarın dışında, doğum yerinin yakınındaysa zombi ondan en az bu kadar ötede, daha dışarıda
## doğar (px; en geniş ekranın yarısından büyük olmalı ki gözünün önünde belirmesin).
@export var spawn_view_clearance := 460.0
## Son zombi ölünce günün kaç saniyede doğacağı (final ve Denek 0 gecelerinde erken şafak yok).
@export var early_dawn_sec := 4.0
## Dalganın yönünü gösteren kırmızı okun geceden kaç saniye önce belireceği.
@export var side_warning_sec := 40.0
## Final gecesi (`final_gecesi` bayrağı): en büyük dalga, iki yönden eşit, tüm türler.
@export var final_count := 60
@export var final_groups := 4
@export var final_runner_ratio := 0.25
## Kullanıcının onayladığı oran (KARARLAR 67); zorluk ötekilerle ayarlanır.
@export var final_brute_ratio := 0.12
@export var final_spitter_ratio := 0.2
## Hikâyeyi hızlı bitirenin finali: `final_early_day`'e kadar bu karışım ve grup sayısı geçerlidir, `final_late_day`'e
## doğru adım adım yukarıdakilere döner. Brute oranı ve zombi sayısı hep aynıdır.
@export var final_early_day := 12
@export var final_late_day := 18
@export var final_early_groups := 4
@export var final_early_runner_ratio := 0.25
@export var final_early_spitter_ratio := 0.2
## Final gecesinde kalan zombilerin hücuma kalktığı gece oranı (`WaveManager.final_charge_due`). 1'den büyük: kapalı.
@export var final_charge_fraction := 0.95
## Büyük dalga (KARARLAR 95): ilk günü ve kaç günde bir geldiği (0: kapalı). O gece sıradan dalga `big_wave_mult`
## katıdır (en çok `big_wave_max_count`), ertesi gece `after_big_mult` katına iner: toplam zorluk aynı kalır.
@export var big_wave_first_day := 5
@export var big_wave_every := 5
@export var big_wave_mult := 1.4
@export var big_wave_max_count := 56
@export var after_big_mult := 0.6
@export var walker_stats: ZombieStats
@export var runner_stats: ZombieStats
@export var brute_stats: ZombieStats
@export var spitter_stats: ZombieStats
@export var denek0_stats: ZombieStats

## GDD 4.3: günler geçtikçe zombiler biraz daha dayanıklı olur (gün başına oran, üst sınırlı).
## Zorluğun asıl kaynağı sayı ve çeşittir; bu küçük bir eklemedir.
@export var health_per_day := 0.01
@export var health_mult_max := 1.25
## GDD 9.4: sıradan dalga yerleşimin büyüklüğüne göre ölçeklenir. Nüfus `settlement_ref_population`
## iken katsayı 1; daha küçük yerleşime daha küçük dalga gelir (alt ve üst sınırlı). Final etkilenmez.
@export var settlement_ref_population := 16
@export var settlement_min_factor := 0.75
@export var settlement_max_factor := 1.1

func health_mult(day: int) -> float:
	return clampf(1.0 + health_per_day * float(maxi(day, 1) - 1), 1.0, maxf(health_mult_max, 1.0))

## Nüfus bilinmiyorsa (0) katsayı 1'dir.
func settlement_factor(population: int) -> float:
	if population <= 0 or settlement_ref_population <= 0:
		return 1.0
	return clampf(float(population) / float(settlement_ref_population), settlement_min_factor, settlement_max_factor)

## Yerleşim nüfusuna göre ölçeklenmiş dalga boyu (en az 1; boş dalga boş kalır).
func scaled_count(count: int, population: int) -> int:
	return maxi(1, roundi(float(count) * settlement_factor(population))) if count > 0 else 0

func is_big_day(day: int) -> bool:
	return big_wave_every > 0 and day >= big_wave_first_day and (day - big_wave_first_day) % big_wave_every == 0

## `count`: günün sıradan (yerleşime göre ölçeklenmiş) dalgası → o gece gerçekten gelecek sayı. `plain`: büyük güne
## denk gelse de sıradan boyda kalan gece (`WaveManager.is_plain_night`: Denek 0'ın gecesi ve ertesi). Büyük günün
## ertesi, büyük dalga gelmemiş olsa da hafiftir.
func night_count(count: int, day: int, plain := false) -> int:
	if count <= 0:
		return count
	if is_big_day(day):
		return count if plain else maxi(mini(roundi(float(count) * big_wave_mult), big_wave_max_count), count)
	if is_big_day(day - 1):
		return maxi(roundi(float(count) * after_big_mult), 1)
	return count

## İlk gece dalgası (oyun iki köylüyle, askersiz başlar). 0: formül geçerli.
@export var first_night_count := 2
## İlk gece zombisi duvara bu kadar (sn) dayanınca üstünden aşar: duvarı savunan yoksa gece uzamaz, duvar
## yıkılmaz ve zombiler tek tek gelir. Duvarın arkasındaki lider daha önce öldürür. 0: kapalı.
@export var first_night_climb_sec := 10.0

func wave_size(day: int, chapter := 0) -> int:
	var d := maxi(day, 1)
	if d == 1 and first_night_count > 0:
		return first_night_count
	var n := float(base_count) + count_per_day * float(d - 1) \
		+ count_per_day_late * float(maxi(d - late_start_day, 0)) \
		+ count_per_chapter * float(maxi(chapter, 0))
	return clampi(int(floor(n)), 1, max_count)

func runner_ratio(day: int) -> float:
	if day < runner_start_day:
		return 0.0
	return minf(runner_ratio_base + runner_ratio_per_day * float(day - runner_start_day), runner_ratio_max)

func runner_count(day: int, chapter := 0) -> int:
	return int(round(float(wave_size(day, chapter)) * runner_ratio(day)))

func brute_ratio(day: int, chapter := 0) -> float:
	return _special_ratio(day, chapter, brute_start_day, brute_start_chapter, brute_ratio_base,
		brute_ratio_per_day, brute_ratio_per_chapter, brute_ratio_max)

func spitter_ratio(day: int, chapter := 0) -> float:
	return _special_ratio(day, chapter, spitter_start_day, spitter_start_chapter, spitter_ratio_base,
		spitter_ratio_per_day, spitter_ratio_per_chapter, spitter_ratio_max)

func _special_ratio(day: int, chapter: int, start_day: int, start_chapter: int, base: float,
		per_day: float, per_chapter: float, max_ratio: float) -> float:
	if day < start_day and chapter < start_chapter:
		return 0.0
	return minf(base + per_day * float(maxi(day - start_day, 0)) + per_chapter * float(maxi(chapter - start_chapter, 0)), max_ratio)

## Tür karışımı: {walker, runner, brute, spitter} sayıları; toplamı wave_size'a eşit.
## Brute ve Spitter, Runner'dan artan yerden (normalde Walker payından) alınır.
func composition(day: int, chapter := 0) -> Dictionary:
	var size := wave_size(day, chapter)
	var runners := mini(runner_count(day, chapter), size)
	var brutes := mini(int(round(float(size) * brute_ratio(day, chapter))), size - runners)
	var spitters := mini(int(round(float(size) * spitter_ratio(day, chapter))), size - runners - brutes)
	return {"walker": size - runners - brutes - spitters, "runner": runners, "brute": brutes, "spitter": spitters}

## Finalin erken (0) ve geç (1) karışımı arasındaki yeri.
func final_weight(day: int) -> float:
	return clampf(float(day - final_early_day) / float(maxi(final_late_day - final_early_day, 1)), 0.0, 1.0)

func final_group_count(day: int) -> int:
	return roundi(lerpf(final_early_groups, final_groups, final_weight(day)))

## Final gecesinin karışımı.
func final_composition(day: int) -> Dictionary:
	var size := final_count
	var w := final_weight(day)
	var runners := int(round(float(size) * lerpf(final_early_runner_ratio, final_runner_ratio, w)))
	var brutes := int(round(float(size) * final_brute_ratio))
	var spitters := int(round(float(size) * lerpf(final_early_spitter_ratio, final_spitter_ratio, w)))
	return {"walker": maxi(size - runners - brutes - spitters, 0), "runner": runners, "brute": brutes, "spitter": spitters}

## Zıt (ikinci) yönden gelen pay (0..side_ratio_max).
func second_side_ratio(day: int, chapter := 0) -> float:
	if day < two_sided_from_day:
		return 0.0
	return clampf(side_ratio_base + side_ratio_per_day * float(maxi(day - 1, 0)) + side_ratio_per_chapter * float(maxi(chapter, 0)), 0.0, side_ratio_max)

func group_count(day: int) -> int:
	return clampi(1 + maxi(day - 1, 0) / maxi(group_every_days, 1), 1, max_groups)

func stats_for(kind: StringName) -> ZombieStats:
	match kind:
		&"runner": return runner_stats
		&"brute": return brute_stats
		&"spitter": return spitter_stats
		&"denek0": return denek0_stats
	return walker_stats

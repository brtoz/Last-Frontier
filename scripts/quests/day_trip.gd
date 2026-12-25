class_name DayTrip
extends RefCounted
## Uzak görev hedefine bugün gidilip dönülebilir mi. Kalan gündüz yetmiyorsa hedef sabaha kalır (`is_deferred`):
## görev satırı ve ok yerleşimi gösterir. `QuestManager` tutar; kayda yazılmaz, yüklenince yeniden hesaplanır.
## Yaralı lider de uzağa yollanmaz: canı dolana kadar satır Karargâh'ı gösterir (`needs_healing`). Yeri olmayan hedefte
## (zombi öldürmek, geceyi atlatmak) uzaktaki lider gece olmadan eve çağrılır (`must_return`).
##
## - Süre liderin yürüyüş hızından ve yoldan hesaplanır: hedefe, oradan Karargâh'a. Yerleşimde hazır araç ve
##   yakıt varsa yürünmeyen yol düşülür.
## - Yerleşimin çevresindeki (`trip_home_px`) hedef hiç bırakılmaz. Hedefe yaklaşmış lider de geri çağrılmaz.
## - Karar titremez: bırakılan hedef sabaha kadar, yaklaşınca verilen izin lider yerleşime dönene kadar geçerlidir.
## - Bir güne sığmayan (ya da zor sığan) hedefte `trip_open_sec`'te yola çıkanın gecikmesi hoş görülür; yoksa o
##   hedef hiç gösterilmezdi. Sığmayan hedefe zamanında çıkan lider yolda oyalansa da geri çağrılmaz: dönse
##   günü boşa gider, ertesi gün de aynısı olur. Bu izin (`FAR`) gece olunca biter.
## - Yolda ağır yaralanan lider en yakın iyileşme yerine (ilk yardım noktası, Selim'in reviri, Karargâh) yollanır
##   (`QuestTarget.heal_x`): eve kadar yürütülürse dönüş yolunda düşüyordu.
## - Kötü geceden sonra uzak hedef yıkılan giderilene kadar bekler, ama iki gün üst üste değil (`holds_for_repairs`).
## - Yerleşimden uzakta düşen lider o gün yeniden uzağa yollanmaz (`leader_fell`).
## - İlk büyük geceden (5.) sonraki büyük günlerde yerleşimdeki lider uzağa yollanmaz: gün hazırlığındır.

const CONFIG: LeaderConfig = preload("res://data/player/leader.tres")
enum Call { NONE, GO, WAIT, FAR }

## Görev kimliği → [hedefin sırası, gün, Call, hedefin x'i].
var _calls := {}
## Liderin yerleşimden uzakta düştüğü son gün.
var _fall_day := 0
## Önce iyileşmesi istenen görevler (kimlik → true); can dolunca silinir.
var _heals := {}
## Geceye hazırlıktan önce iyileşmesi isteniyor mu.
var _prep_heal := false
## Yeri olmayan hedefte eve çağrıldı mı; eve varınca silinir.
var _returning := false
## Yolda ağır yaralanıp eve dönerken önce ilk yardıma çağrıldı mı; can dolunca silinir.
var _way_heal := false
## Yıkılan yüzünden bekletilen son gün; o gün lider uzağa çıktı mı; bugün beklemesin mi.
var _hold_day := 0
var _went_out := false
var _is_free := false

## Lider düştü. Karargâh'ta yarı canla kalkar; satır onu aynı gün aynı yola göndermesin.
func leader_fell(tree: SceneTree, x: float) -> void:
	if not is_home(tree, x):
		_fall_day = DayNightManager.day
		_calls.clear()

func is_deferred(tree: SceneTree, quest_id: StringName, objective: int, goal_x: float) -> bool:
	var player := tree.get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if is_nan(goal_x) or player == null or is_home(tree, goal_x):
		_calls.erase(quest_id)
		return false
	var today := DayNightManager.day
	var last: Array = _calls.get(quest_id, [])
	# Aynı hedefin yeri değiştiyse (tükenen yığından sonraki) yeniden sorulur.
	var is_first: bool = last.is_empty() or last[0] != objective or last[1] != today or absf(last[3] - goal_x) > CONFIG.trip_near_px
	var state: Call = Call.NONE if is_first else last[2]
	var x := player.global_position.x
	var home := is_home(tree, x)
	var hq_x := SettlementBounds.hq_x(tree)
	var vehicle := Vehicle.find(tree)
	if vehicle != null and vehicle.at_home() and not home:
		vehicle = null  # yayan çıkıldı, araç geride
	var there := path(x, goal_x, vehicle)
	if there <= maxf(CONFIG.trip_near_px, path(x, hq_x, vehicle) * CONFIG.trip_near_ratio):
		state = Call.GO
	elif (_fall_day == today and (home or state != Call.GO)) or (home and _is_horde_day(tree)):
		state = Call.WAIT
	elif state == Call.NONE or (home and state != Call.WAIT) or (state == Call.FAR and DayNightManager.is_night()):
		var back := path(goal_x, hq_x, vehicle)
		var speed := maxf(player.speed, 1.0)
		var day := DayNightManager.day_length
		var over := (path(hq_x, goal_x, vehicle) + back) / speed + CONFIG.trip_margin_sec - day
		var late := maxf(CONFIG.trip_open_sec + over, 0.0)
		var need := (there + back) / speed + (CONFIG.trip_margin_sec if home else 0.0)
		if home and is_first:
			need += CONFIG.trip_first_sec
		var left := 0.0 if DayNightManager.is_night() else day - DayNightManager.phase_time
		if left + late < need:
			state = Call.WAIT
		else:
			state = Call.FAR if home and over > 0.0 else Call.NONE
	_calls[quest_id] = [objective, today, state, goal_x]
	return state == Call.WAIT

## Hedef bugün açık ama gidiş dönüşü bir güne sığmıyor mu: satır, dönüşün geceye kalabileceğini söyler.
func may_return_late(quest_id: StringName) -> bool:
	var last: Array = _calls.get(quest_id, [])
	return not last.is_empty() and last[1] == DayNightManager.day and last[2] == Call.FAR

## Hedef bugün açık (`is_deferred` false) ama lider önce iyileşmeli mi. Yerleşimdeyken can `trip_health_ratio`'nun
## altındaysa; yoldayken `trip_health_out_ratio`'nun altındaysa, hedef yerleşimden yakın olsa bile. Can dolana kadar sürer
## (titremez); yalnız hedefin dibindeki (`trip_heal_near_px`) lidere sorulmaz, sonraki hedefte yine sorulur. Düşmüş lider Karargâh'ta yarı canla kalkacağı için yaralı sayılır:
## sabah satır önce hedefi yazıp vazgeçmez. Gece ve Karargâh yokken istenmez.
func needs_healing(tree: SceneTree, quest_id: StringName, goal_x: float) -> bool:
	var player := tree.get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if is_nan(goal_x) or player == null or is_home(tree, goal_x) or DayNightManager.is_night() \
			or absf(goal_x - player.global_position.x) <= CONFIG.trip_heal_near_px or SettlementBounds.headquarters(tree) == null:
		_heals.erase(quest_id)
		return false
	var ratio := player.health.health / maxf(player.health.max_health, 1.0)
	if player.is_dead:
		_heals[quest_id] = true
	elif ratio >= CONFIG.trip_healed_ratio:
		_heals.erase(quest_id)
	elif is_home(tree, player.global_position.x):
		if ratio < CONFIG.trip_health_ratio:
			_heals[quest_id] = true
	elif ratio < CONFIG.trip_health_out_ratio:
		_heals[quest_id] = true
	return _heals.has(quest_id)

## Eve dönen (hedefi yarına kalmış ya da yeri olmayan) ağır yaralı lider önce yolunun üstündeki ilk yardıma uğramalı mı.
## `heal_x`: yolunun üstündeki en yakın iyileşme yeri (`QuestTarget.heal_x`); Karargâh'sa false. Can dolana kadar sürer.
func needs_way_healing(tree: SceneTree, heal_x: float) -> bool:
	var player := tree.get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if player == null or player.is_dead or is_home(tree, player.global_position.x) \
			or is_home(tree, heal_x):
		_way_heal = false
		return false
	var ratio := player.health.health / maxf(player.health.max_health, 1.0)
	_way_heal = ratio < (CONFIG.trip_healed_ratio if _way_heal else CONFIG.trip_health_out_ratio)
	return _way_heal

## Yerleşimdeki lider, gecenin yıktığı (`is_broken`: `NightPrep.is_broken`) giderilene kadar uzak hedefe çıkmasın mı. Dün de bekleyip
## hiç çıkamadıysa bugün beklemez: her gece bir duvarı yıkılan yerleşimde hikâye durmasın.
func holds_for_repairs(tree: SceneTree, is_broken: bool) -> bool:
	var today := DayNightManager.day
	if today < CONFIG.prep_first_from_day or DayNightManager.is_night():
		return false
	var player := tree.get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if player == null or not is_home(tree, player.global_position.x):
		_went_out = true
		return false
	if not is_broken:
		return false
	if _hold_day != today:
		_is_free = _hold_day == today - 1 and not _went_out and not _is_free
		_went_out = false
		_hold_day = today
	return not _is_free

## Yeri olmayan hedefte dışarıdaki lider eve dönmeli mi: dönüş yolu ve pay kalan gündüzü doldurunca, ağır yaralıyken ya
## da gece. Eve varana kadar sürer.
func must_return(tree: SceneTree) -> bool:
	var player := tree.get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if player == null or is_home(tree, player.global_position.x):
		_returning = false
		return false
	var left := 0.0 if DayNightManager.is_night() else DayNightManager.day_length - DayNightManager.phase_time
	var back := path(player.global_position.x, SettlementBounds.hq_x(tree), Vehicle.find(tree)) / maxf(player.speed, 1.0)
	if left < back + CONFIG.trip_margin_sec or player.health.health < player.health.max_health * CONFIG.trip_health_out_ratio:
		_returning = true
	return _returning

## Yerleşimde geceye hazırlanan lider önce iyileşmeli mi: uzun yoldan ağır yaralı dönen, duvara o canla dikilmesin.
## `prep_health_from_day`'den önce istenmez.
func needs_prep_healing(tree: SceneTree) -> bool:
	var player := tree.get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if player == null or player.is_dead or DayNightManager.is_night() or DayNightManager.day < CONFIG.prep_health_from_day \
			or not is_home(tree, player.global_position.x) or SettlementBounds.headquarters(tree) == null:
		_prep_heal = false
		return false
	var ratio := player.health.health / maxf(player.health.max_health, 1.0)
	_prep_heal = ratio < (CONFIG.trip_healed_ratio if _prep_heal else CONFIG.prep_health_ratio)
	return _prep_heal

## Bu gece büyük dalga var mı; ilk büyük gece (kendi görevi var) sayılmaz.
static func _is_horde_day(tree: SceneTree) -> bool:
	var wm := tree.get_first_node_in_group(WaveManager.GROUP) as WaveManager
	return wm != null and DayNightManager.day > wm.config.big_wave_first_day and wm.is_big_tonight()

## x yerleşimin çevresinde mi: dış duvarlar, kamplar ve komşu bölgenin girişindeki engel dahil.
static func is_home(tree: SceneTree, x: float) -> bool:
	return absf(x - SettlementBounds.hq_x(tree)) <= CONFIG.trip_home_px

## İki nokta arasında yürünecek yol (px). Araç kullanılabiliyorsa onun kısalttığı yol. Dönüş yakıtı da sayılır:
## yakıt yalnız gidişe yetiyorsa araç hesaba girmez.
static func path(from_x: float, to_x: float, vehicle: Vehicle) -> float:
	var walk := absf(to_x - from_x)
	if vehicle == null or not vehicle.is_repaired():
		return walk
	var away := vehicle.location
	var trips := 1
	if vehicle.at_home():
		var r := RegionManager.region_at(to_x if absf(to_x) > absf(from_x) else from_x)
		if r == null or not vehicle.destinations().has(r.id):
			return walk
		away = r.id
		trips = 2
	if ResourceManager.get_amount(Const.RES_FUEL) < vehicle.fuel_cost(away) * trips:
		return walk
	var ends := [vehicle.parking_x, vehicle.entrance_x(away)]
	return minf(walk, minf(absf(from_x - ends[0]) + absf(to_x - ends[1]), absf(from_x - ends[1]) + absf(to_x - ends[0])))

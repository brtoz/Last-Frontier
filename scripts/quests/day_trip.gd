class_name DayTrip
extends RefCounted
## Uzak görev hedefine bugün gidilip dönülebilir mi. Kalan gündüz yetmiyorsa hedef sabaha kalır (`is_deferred`):
## görev satırı ve ok yerleşimi gösterir. `QuestManager` tutar; kayda yazılmaz, yüklenince yeniden hesaplanır.
##
## - Süre liderin yürüyüş hızından ve yoldan hesaplanır: hedefe, oradan Karargâh'a. Yerleşimde hazır araç ve
##   yakıt varsa yürünmeyen yol düşülür.
## - Yerleşimin çevresindeki (`trip_home_px`) hedef hiç bırakılmaz. Hedefe yaklaşmış lider de geri çağrılmaz.
## - Karar titremez: bırakılan hedef sabaha kadar, yaklaşınca verilen izin lider yerleşime dönene kadar geçerlidir.
## - Bir güne sığmayan (ya da zor sığan) hedefte `trip_open_sec`'te yola çıkanın gecikmesi hoş görülür; yoksa o
##   hedef hiç gösterilmezdi.

const CONFIG: LeaderConfig = preload("res://data/player/leader.tres")
enum Call { NONE, GO, WAIT }

## Görev kimliği → [hedefin sırası, gün, Call].
var _calls := {}

func is_deferred(tree: SceneTree, quest_id: StringName, objective: int, goal_x: float) -> bool:
	var player := tree.get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if is_nan(goal_x) or player == null or is_home(tree, goal_x):
		_calls.erase(quest_id)
		return false
	var last: Array = _calls.get(quest_id, [])
	var state: Call = last[2] if last.size() == 3 and last[0] == objective and last[1] == DayNightManager.day else Call.NONE
	var x := player.global_position.x
	var home := is_home(tree, x)
	var hq_x := SettlementBounds.hq_x(tree)
	var vehicle := Vehicle.find(tree)
	if vehicle != null and vehicle.at_home() and not home:
		vehicle = null  # yayan çıkıldı, araç geride
	var there := path(x, goal_x, vehicle)
	if there <= maxf(CONFIG.trip_near_px, path(x, hq_x, vehicle) * CONFIG.trip_near_ratio):
		state = Call.GO
	elif state == Call.NONE or (state == Call.GO and home):
		var back := path(goal_x, hq_x, vehicle)
		var speed := maxf(player.speed, 1.0)
		var day := DayNightManager.day_length
		var late := maxf(CONFIG.trip_open_sec + CONFIG.trip_margin_sec + (path(hq_x, goal_x, vehicle) + back) / speed - day, 0.0)
		var need := (there + back) / speed + (CONFIG.trip_margin_sec if home else 0.0)
		var left := 0.0 if DayNightManager.is_night() else day - DayNightManager.phase_time
		state = Call.WAIT if left + late < need else Call.NONE
	_calls[quest_id] = [objective, DayNightManager.day, state]
	return state == Call.WAIT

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

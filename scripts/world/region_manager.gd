extends Node
## Bölge yöneticisi (autoload). Sahnedeki `regions` grubundaki Region düğümlerini izler:
## oyuncunun bulunduğu bölge, kilitli/açık bölgeler ve uzak bölgelerin devre dışı bırakılması.

## Oyuncuya bu kadar yakın (veya yerleşimi içeren) bölgeler etkin kalır.
const ACTIVE_MARGIN := 1200.0
const UPDATE_INTERVAL := 0.25

## B3 (GDD 17.6) bölgesel yükleme ayarları. Etkin bölgelerin içinde de odaktan bu kadar uzak içerik
## parçaları (karşılaşma, pickup, sandık, engel...) uyutulur. 0 kapatır (yalnız bölge düzeyi).
## Görüş yarı genişliği 320 + dolaşan zombi tasması (200) + pay.
var chunk_margin := 900.0
## Oyuncu iki yenileme arasında bu kadar yer değiştirirse (araç yolculuğu, ışınlanma) hemen yenilenir.
var teleport_distance := 400.0
## false: bölgesel yükleme kapalı, her şey etkin (ölçüm/karşılaştırma için).
var enabled := true
## Son yenilemede uyuyan içerik parçası sayısı (ölçüm ve test için).
var sleeping_chunks := 0

var current_region: Region = null
## Kayıttan gelen ya da oyunda açılan bölge kimlikleri (varsayılanı kilitli olanlar dahil).
var _unlocked_ids: Array[StringName] = []
var _timer := 0.0
var _last_focus_x := 0.0

func _ready() -> void:
	add_to_group(Const.GROUP_SAVEABLE)

func reset() -> void:
	current_region = null
	_unlocked_ids.clear()
	_timer = 0.0
	_last_focus_x = 0.0
	sleeping_chunks = 0

func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		var p := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
		if p == null or absf(p.global_position.x - _last_focus_x) < teleport_distance:
			return
	_timer = UPDATE_INTERVAL
	refresh()

## Bölgeleri günceller: kilit durumları, oyuncunun bölgesi, etkinlik.
func refresh() -> void:
	var player := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
	var focus_x := player.global_position.x if player else 0.0
	_last_focus_x = focus_x
	sleeping_chunks = 0
	for r in regions():
		if _unlocked_ids.has(r.id):
			r.is_unlocked = true
		var near := r.x_max() > focus_x - ACTIVE_MARGIN and r.x_min() < focus_x + ACTIVE_MARGIN
		r.set_active(not enabled or near or r.contains_x(0.0))
		if r.is_active:
			sleeping_chunks += r.update_chunks(focus_x, chunk_margin if enabled else 0.0)
	var here := region_at(focus_x)
	if here != current_region and here != null:
		current_region = here
		EventBus.region_entered.emit(here)

## Soldan sağa sıralı bölgeler.
func regions() -> Array[Region]:
	var out: Array[Region] = []
	if not is_inside_tree():
		return out
	for n in get_tree().get_nodes_in_group(Const.GROUP_REGIONS):
		if n is Region:
			out.append(n)
	out.sort_custom(func(a: Region, b: Region) -> bool: return a.x_min() < b.x_min())
	return out

func get_region(region_id: StringName) -> Region:
	for r in regions():
		if r.id == region_id:
			return r
	return null

func region_at(x: float) -> Region:
	for r in regions():
		if r.contains_x(x):
			return r
	return null

func is_unlocked(region_id: StringName) -> bool:
	var r := get_region(region_id)
	return r != null and r.is_unlocked

## Bölgeyi açar (engel temizlenince H çağırır). Zaten açıksa bir şey yapmaz.
func unlock(region_id: StringName) -> void:
	var r := get_region(region_id)
	if r == null:
		push_error("Bilinmeyen bölge: %s" % region_id)
		return
	if not _unlocked_ids.has(region_id):
		_unlocked_ids.append(region_id)
	if r.is_unlocked:
		return
	r.is_unlocked = true
	EventBus.region_unlocked.emit(r)

func unlocked_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for r in regions():
		if r.is_unlocked:
			out.append(r.id)
	return out

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "regions"

func get_save_data() -> Dictionary:
	return {"unlocked": unlocked_ids().map(func(s: StringName) -> String: return String(s))}

func load_save_data(data: Dictionary) -> void:
	_unlocked_ids.clear()
	for s in data.get("unlocked", []):
		_unlocked_ids.append(StringName(s))
	for r in regions():
		r.is_unlocked = r.unlocked_by_default or _unlocked_ids.has(r.id)
	refresh()

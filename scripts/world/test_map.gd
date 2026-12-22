extends Node2D
## Oyun haritası. Gündüz/gece renk geçişi `Visuals/DayNight` (DayNightVisual, S) düğümündedir.

## Keşif zombi grupları bu günden önce ortaya çıkmaz: oyun başlar başlamaz çevrede zombi olmasın
## (ilk gün Karargâh'ı kurma ve toparlanma günüdür). 1: hemen.
@export var encounter_first_day := 2

## Kingdom tarzı açılış: yeni oyunda yalnız Karargâh'ın kaba inşaatı görünür. Karargâh kurulunca iki
## yanındaki ilk bina noktası, iki yakın duvar ve iki kule açılır. Bir yanda ilk bina kurulunca o yanda aynı anda
## `OPEN_PER_SIDE` kurulmamış nokta açık durur; kilitli nokta (`BuildSite.is_gated`) sayılmaz, arkasını bekletmez.
## İki yakın duvar kurulunca dış duvarlar açılır; yakın duvarın ötesindeki bina noktaları ancak o yandaki dış
## duvar kurulunca sıraya girer.
@export var progressive_reveal := true
const HQ_SITE := "Headquarters"
const OPEN_PER_SIDE := 2
## Yakın halka [sol, sağ]. Dış duvarların adları eski kayıtlar için değişmedi.
const NEAR_WALLS: Array[String] = ["WallNearLeft", "WallNearRight"]
const OUTER_WALLS: Array[String] = ["WallLeft", "WallRight"]
## Karargâh'la birlikte açılan, bina zincirine girmeyen noktalar.
const RING_SITES: Array[String] = ["WallNearLeft", "WallNearRight", "Tower", "TowerRight"]

func _sites() -> Array:
	var root := get_node_or_null("BuildSites")
	var out: Array = []
	if root:
		for c in root.get_children():
			if c is BuildSite:
				out.append(c)
	return out

## Yeni oyun: Karargâh dışındaki boş noktaları gizler (kayıt yüklenirse kayıttaki durum geçerli olur).
func _hide_sites_for_new_game() -> void:
	for s: BuildSite in _sites():
		if String(s.name) != HQ_SITE and s.state == BuildSite.State.EMPTY:
			s.set_revealed(false)

## Kurallara göre açılması gereken noktaları açar (açılan nokta bir daha kapanmaz).
func refresh_reveals() -> void:
	if not progressive_reveal:
		return
	var hq: BuildSite = null
	var sites := _sites()
	for s: BuildSite in sites:
		if String(s.name) == HQ_SITE:
			hq = s
	if hq == null or hq.state != BuildSite.State.BUILT:
		return
	var by_name := {}
	for s: BuildSite in sites:
		by_name[String(s.name)] = s
	var ring_closed := true
	for nm in RING_SITES:
		if by_name.has(nm):
			(by_name[nm] as BuildSite).set_revealed(true)
	for nm in NEAR_WALLS:
		ring_closed = ring_closed and _is_built(by_name.get(nm))
	if ring_closed:
		for nm in OUTER_WALLS:
			if by_name.has(nm):
				(by_name[nm] as BuildSite).set_revealed(true)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var near := by_name.get(NEAR_WALLS[i]) as BuildSite
		var near_dist := absf(near.global_position.x - hq.global_position.x) if near else INF
		var inner: Array = []
		var outer: Array = []
		for s: BuildSite in sites:
			var nm := String(s.name)
			var dx := s.global_position.x - hq.global_position.x
			if s == hq or RING_SITES.has(nm) or OUTER_WALLS.has(nm) or signf(dx) != side:
				continue
			(outer if absf(dx) > near_dist else inner).append(s)
		_sort_outward(inner, hq.global_position.x)
		if _is_built(by_name.get(OUTER_WALLS[i])):
			_sort_outward(outer, hq.global_position.x)
			inner.append_array(outer)
		_reveal_chain(inner)

func _is_built(s: BuildSite) -> bool:
	return s != null and s.state == BuildSite.State.BUILT

func _sort_outward(chain: Array, hq_x: float) -> void:
	chain.sort_custom(func(a: BuildSite, b: BuildSite) -> bool:
		return absf(a.global_position.x - hq_x) < absf(b.global_position.x - hq_x))

## İçten dışa: sıradaki kilitsiz noktalar açılır (yanda bina yokken bir, sonra `OPEN_PER_SIDE`). Aradaki kurulu ve
## kilitli noktalar da açılır ama sayılmaz. İnşaatı süren nokta yerini bina bitince bırakır.
func _reveal_chain(chain: Array) -> void:
	var left := OPEN_PER_SIDE if chain.any(_is_built) else 1
	for s: BuildSite in chain:
		s.set_revealed(true)
		if not _is_built(s) and (s.state == BuildSite.State.BUILDING or not s.is_gated()):
			left -= 1
			if left <= 0:
				return

var _reveal_poll := 0.0

## Açılma kuralları olaylara ek olarak yarım saniyede bir de denetlenir (yükleme, anında kurulum gibi
## olay yaymayan yollar kaçmasın).
func _process(delta: float) -> void:
	if not progressive_reveal:
		return
	_reveal_poll -= delta
	if _reveal_poll <= 0.0:
		_reveal_poll = 0.5
		refresh_reveals()

func _ready() -> void:
	if progressive_reveal:
		_hide_sites_for_new_game()
		EventBus.building_completed.connect(func(_b: Node) -> void: refresh_reveals.call_deferred())
		EventBus.story_flag_set.connect(func(_f: StringName) -> void: refresh_reveals.call_deferred())
		refresh_reveals.call_deferred()
	# Noktaların ilk grubu ertelenmiş çağrıyla doğar; ondan önce ayarlanır.
	for p in find_children("*", "EncounterPoint", true, false):
		(p as EncounterPoint).first_spawn_day = encounter_first_day

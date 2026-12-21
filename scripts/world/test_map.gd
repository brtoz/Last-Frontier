extends Node2D
## Oyun haritası. Gündüz/gece renk geçişi `Visuals/DayNight` (DayNightVisual, S) düğümündedir.

## Keşif zombi grupları bu günden önce ortaya çıkmaz: oyun başlar başlamaz çevrede zombi olmasın
## (ilk gün Karargâh'ı kurma ve toparlanma günüdür). 1: hemen.
@export var encounter_first_day := 2

## Kingdom tarzı açılış: yeni oyunda yalnız Karargâh'ın kaba inşaatı görünür. Karargâh kurulunca iki
## yanındaki nokta ve iki duvar noktası açılır; sonra kurulan her nokta o yandaki bir sonrakini açar.
@export var progressive_reveal := true
const HQ_SITE := "Headquarters"
const WALL_SITES: Array[String] = ["WallLeft", "WallRight"]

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
	for side in [-1.0, 1.0]:
		var chain: Array = []
		for s: BuildSite in sites:
			var nm := String(s.name)
			if WALL_SITES.has(nm):
				s.set_revealed(true)
			elif s != hq and signf(s.global_position.x - hq.global_position.x) == side:
				chain.append(s)
		chain.sort_custom(func(a: BuildSite, b: BuildSite) -> bool:
			return absf(a.global_position.x - hq.global_position.x) < absf(b.global_position.x - hq.global_position.x))
		# İçten dışa: nokta açılır; kurulmuşsa ya da hikâye kilidindeyse zincir bir sonrakine geçer.
		for s: BuildSite in chain:
			s.set_revealed(true)
			var story_locked := s.required_flag != &"" and not StoryState.has_flag(s.required_flag)
			if s.state != BuildSite.State.BUILT and not story_locked:
				break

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

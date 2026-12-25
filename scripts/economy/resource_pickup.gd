class_name ResourcePickup
extends Interactable
## Haritadaki kaynak yığını (GDD 7.2). Tam miktarı `amount` × `uses` birimdir; bitince gizlenir ve
## etkileşime kapanır (düğüm silinmez).
## Oyuncu tek dokunuşla çantasına (PlayerBag, KARARLAR 59) sığan her şeyi alır; sığmayan yığında kalır.
## Çanta doluyken istem "Çanta dolu" olur ve dokunuş reddedilir. Çantası olmayan aktör doğrudan stoğa ekler.
## Aşama 1a (`GatherConfig.types` türleri, `renews` açıkken):
## - Köylüler için bitmeyen bir Job.Type.GATHER işi ilan eder. Aciliyeti (`need_score`) üretim binalarıyla aynı
##   ölçektedir; toplanamıyorsa (boş, uzak, tehlikeli, depo dolu, akşam) negatiftir. Yükü köylü (Unit) taşır.
## - Gün doğumunda tam miktarın `refill_ratio` kadarı geri gelir; köylülerin menzilindeki yığın gün içinde de
##   her `regrow_sec` saniyede `regrow_ratio` kadar dolar. İkisi de nüfusla büyür.
## `source` atanmışsa yığın yerine kaynağın geldiği yer (ağaç, hurda, çalı) çizilir ve boşalınca da yerinde durur.

const CONFIG: GatherConfig = preload("res://data/economy/gather.tres")

@export_enum("wood", "metal", "food", "ammo", "medicine", "fuel") var resource_type: String = "wood"
## Bir kullanımın miktarı (bölge çarpanı bunu ölçekler).
@export var amount := 2
## Kullanım sayısı.
@export var uses := 3
## Kayıt kimliği; boşsa düğüm adı kullanılır.
@export var pickup_id := ""
## Köylüler toplar ve sabah yenilenir. Karşılaşma ödüllerinde kapalı.
@export var renews := true
## Yığının yerine geçen çevre nesnesi (boşsa eski yığın çizimi) ve aynalanması.
@export var source: HarvestSource
@export var source_mirrored := false

## Kalan kullanım; sonuncusundan `taken` kadarı alınmıştır (0..amount-1).
var remaining := 0
var taken := 0
## Köylülerin GATHER işi (yoksa null).
var job: Job = null
## Yenilenmenin en son işlendiği gün.
var _last_day := 1
## Gün içi dolumun bugün işlenmiş adım sayısı.
var _regrow_step := 0

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_SAVEABLE)
	remaining = uses
	if source != null:
		_add_harvest()
	_last_day = DayNightManager.day
	if is_gatherable():
		job = Job.new(Job.Type.GATHER, self, INF)
		job.product = StringName(resource_type)
		job.urgency = need_score
		JobBoard.post(job)
		EventBus.day_started.connect(_on_day_started)
	_regrow_step = _current_regrow_step()
	set_process(job != null and CONFIG.regrow_sec > 0.0)
	_refresh()

var _harvest: HarvestVisual

## Eski yığın çizimi gizlenir (düğümler kalır), yerine `source` gelir.
func _add_harvest() -> void:
	for c in get_children():
		if c is CanvasItem and not c is CollisionShape2D:
			(c as CanvasItem).visible = false
	_harvest = HarvestVisual.new()
	_harvest.name = "Harvest"
	_harvest.source = source
	_harvest.mirrored = source_mirrored
	_harvest.pickup = self
	add_child(_harvest)
	_place_harvest.call_deferred()

## Sahnede `source` verilmemiş yığını sonradan çevre nesnesine çevirir (`RegionAmbience.border_sources`).
func dress(s: HarvestSource, mirrored := false) -> void:
	if source != null or s == null:
		return
	source = s
	source_mirrored = mirrored
	_add_harvest()
	_refresh()

func _place_harvest() -> void:
	if is_inside_tree() and is_instance_valid(_harvest):
		_harvest.attach_to_world(self)

func harvest_visual() -> HarvestVisual:
	return _harvest

func top_y() -> float:
	return source.label_y if source != null else super.top_y()

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_harvest) and _harvest.get_parent() != self:
		_harvest.queue_free()

func _exit_tree() -> void:
	if job != null:
		JobBoard.cancel(job)
		job = null

func is_gatherable() -> bool:
	return renews and CONFIG.types.has(StringName(resource_type))

func can_interact(_actor: Node) -> bool:
	return remaining > 0

func get_prompt() -> String:
	if _is_bag_full():
		return tr("Çanta dolu")
	return tr("Topla: %d %s") % [units_left(), tr(BuildingData.RESOURCE_NAMES.get(StringName(resource_type), resource_type))]

## Dünyada kaynağın simgesi ve kalan miktarı; çanta doluysa yalnız o.
func get_short_prompt() -> String:
	return get_prompt() if _is_bag_full() else str(units_left())

func prompt_icon() -> StringName:
	return &"" if _is_bag_full() else StringName(resource_type)

func _is_bag_full() -> bool:
	var bag := _player_bag()
	return bag != null and bag.is_full()

func units_max() -> int:
	return amount * uses

func units_left() -> int:
	return maxi(remaining * amount - taken, 0)

## En çok `n` birim alır; alınan miktarı döner.
func take(n: int) -> int:
	var got := clampi(n, 0, units_left())
	_set_units(units_left() - got)
	return got

## Birim ekler (yenilenme, depoya sığmayan yük); tam miktarı aşmaz.
func put_back(n: int) -> void:
	_set_units(units_left() + maxi(n, 0))

func _set_units(n: int) -> void:
	var u := clampi(n, 0, units_max())
	remaining = ceili(float(u) / maxi(amount, 1))
	taken = remaining * amount - u
	_refresh()

func _on_interact(actor: Node) -> void:
	var type := StringName(resource_type)
	var bag := PlayerBag.of(actor)
	var got := units_left()
	if bag != null:
		got = bag.add(type, got)
		if got <= 0:
			deny()
			return
	else:
		ResourceManager.add(type, got)
	play_gather_sound()
	take(got)

func play_gather_sound() -> void:
	AudioManager.play_sfx(StringName("sfx_gather_" + resource_type), global_position)

# --- Köylüler (GATHER) ---
## Bu yığından toplamanın aciliyeti: kaynağın stoğu ne kadar düşükse o kadar yüksek (0..1).
## Köylü şu an toplayamıyorsa -1.
func need_score() -> float:
	var x := global_position.x
	if units_left() <= 0 or not is_in_reach():
		return -1.0
	# İlk gün önce Karargâh kurulur. Sonradan yıkılırsa köylüler yine çalışır (odunsuz kalınmasın).
	if Settlement.hq_level <= 0 and DayNightManager.day <= 1:
		return -1.0
	var free := ResourceManager.free_space(StringName(resource_type))
	if free >= 0 and free < CONFIG.carry_amount:
		return -1.0
	if not SettlementBounds.contains(get_tree(), x) and _dusk_is_near():
		return -1.0
	if TargetIndex.nearest_in_groups(get_tree(), Unit.ZOMBIE_GROUPS, global_position, CONFIG.danger_radius) != null:
		return -1.0
	return ResourceManager.need_ratio(StringName(resource_type))

func _dusk_is_near() -> bool:
	if DayNightManager.is_night():
		return true
	var left := DayNightManager.current_phase_length() - DayNightManager.phase_time
	return left < CONFIG.last_trip_sec * DayNightManager.time_scale

# --- Yenilenme ---
func _on_day_started(day: int) -> void:
	# Yüklemede gün sinyali yeniden yayılır; o zaman miktarı kayıt belirler.
	if day > _last_day and not SaveManager.is_loading():
		refill()
		_regrow_step = 0
	_last_day = day

## `ratio`: tam miktarın geri gelen payı (< 0: sabah payı); nüfus katsayısı eklenir.
func refill(ratio := -1.0) -> void:
	var r := CONFIG.refill_ratio if ratio < 0.0 else ratio
	put_back(ceili(units_max() * r * CONFIG.refill_factor(Settlement.population())))

func _process(_delta: float) -> void:
	var step := _current_regrow_step()
	if step == _regrow_step:
		return
	# Uyuyan bölgede kaçan adımlar birlikte işlenir. Köylülerin gitmediği yığın gün içinde dolmaz.
	var n := step - _regrow_step
	_regrow_step = step
	if n > 0 and is_in_reach():
		refill(CONFIG.regrow_ratio * n)

func _current_regrow_step() -> int:
	return int(DayNightManager.phase_time / CONFIG.regrow_sec) if CONFIG.regrow_sec > 0.0 and not DayNightManager.is_night() else _regrow_step

## Köylülerin çalışma alanında mı: sınırın `max_outside` yakını ve yerleşimin bölgesi (komşu bölgeler oyuncuya kalır).
func is_in_reach() -> bool:
	var x := global_position.x
	return SettlementBounds.contains(get_tree(), x, CONFIG.max_outside) \
			and RegionManager.region_at(x) == RegionManager.region_at(SettlementBounds.CENTER_X)

## İstem için oyuncunun çantası (yoksa null): bu nesneyi seçmiş oyuncu, yoksa en yakın oyuncu.
func _player_bag() -> PlayerBag:
	if not is_inside_tree():
		return null
	var best: Node2D = null
	var best_d := INF
	for p in get_tree().get_nodes_in_group(Const.GROUP_PLAYER):
		if not p is Node2D:
			continue
		if p.get("current_target") == self:
			return PlayerBag.of(p)
		var d := global_position.distance_squared_to((p as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = p
	return PlayerBag.of(best)

func is_depleted() -> bool:
	return remaining <= 0

func _refresh() -> void:
	visible = remaining > 0 or source != null
	if _harvest != null:
		_harvest.show_ratio(float(units_left()) / maxi(units_max(), 1))
	if job != null:
		job.max_workers = clampi(ceili(float(units_left()) / CONFIG.carry_amount), 1, CONFIG.max_gatherers)
	set_deferred("monitorable", remaining > 0)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "pickup:" + (pickup_id if pickup_id != "" else String(name))

func get_save_data() -> Dictionary:
	return {"remaining": remaining, "taken": taken, "day": _last_day, "regrow": _regrow_step}

func load_save_data(data: Dictionary) -> void:
	remaining = clampi(int(data.get("remaining", uses)), 0, uses)
	taken = clampi(int(data.get("taken", 0)), 0, maxi(amount - 1, 0)) if remaining > 0 else 0
	# Sabah kaydı yenilenmeden hemen önce alınmış olabilir: o günün payı burada verilir. Eski kayıtta gün yok.
	var saved_day := int(data.get("day", DayNightManager.day))
	_last_day = DayNightManager.day
	if is_gatherable() and saved_day < _last_day:
		refill()
	# Eski kayıtta alan yok: bugünün geçmiş adımları verilmez.
	_regrow_step = int(data.get("regrow", _current_regrow_step())) if saved_day == _last_day else 0
	_refresh()

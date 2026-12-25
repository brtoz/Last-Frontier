class_name BuildSite
extends Interactable
## Sabit inşa noktası (GDD 8.1). Oyuncu etkileşince maliyet ödenir, JobBoard'a BUILD işi
## ilan edilir ve liderin peşindeki köylüler (yoksa en yakın boş köylü) o işe girer; iş bitince bina oluşur. Bina yıkılınca nokta yeniden kullanılabilir olur.
## Geliştirme (GDD 8.3, N): bina kuruluyken (BUILT) bir sonraki seviye varsa etkileşim "Geliştir" olur:
## seviye maliyeti ödenir, yine BUILD işi ilan edilir (bina bu sırada çalışmaya devam eder); iş bitince
## `Building.set_level()` ve `EventBus.building_upgraded(building, level)`. Seviye kayda girer.

enum State { EMPTY, BUILDING, BUILT }

## Kurulacak bina (data/buildings/*.tres).
@export var building_data: BuildingData
## D (işçiler) gelene kadar: iş, sahipsizken kendiliğinden ilerler.
@export var debug_auto_build := false
## Otomatik inşada saniyedeki iş miktarı.
@export var debug_build_speed := 1.0
## İşçiler PRODUCE işini almıyorken (J gelene kadar): üretim binasının sahipsiz yuvaları gündüz
## kendiliğinden çalışır (ProductionBuilding.debug_auto_produce).
@export var debug_auto_produce := false
## Otomatik üretimde yuva başına saniyedeki iş.
@export var debug_produce_speed := 1.0
## Kayıt kimliği; boşsa düğüm adı kullanılır. Haritadaki her noktada benzersiz olmalı.
@export var site_id := ""

## > 0 ise yeni oyunda bina bu seviyede kurulu gelir (A2: Karargâh seviye 1). Kayıt yüklenirse kayıttaki
## durum geçerlidir; kayıtta bu nokta yoksa (1.0.0 kayıtları) kurulu kalır.
@export var prebuilt_level := 0
## > 0 ise, bu noktayı içermeyen eski bir kayıt yüklendiğinde bina bu seviyede kurulu gelir
## (1.0.0 kayıtlarında Karargâh noktası yoktu; yeni oyunda Karargâh'ı oyuncu kurar).
@export var legacy_prebuilt_level := 0
## true ise Karargâh kurulmadan bu noktada inşaat başlatılamaz (yerleşim önce Karargâh'la başlar).
@export var requires_hq := false

@export_group("Hikâye kilidi (X2)")
## Boş değilse bu hikâye bayrağı (StoryState) konana kadar nokta kilitli: inşa edilemez, istemde
## "kilitli: <neden>" görünür (HIKAYE: Araştırma Masası `bolum3_tamam`).
## Bayrak kayda girdiği için yüklemede durum kendiliğinden doğru. Kurulmuş binaya etkisi yok.
@export var required_flag: StringName = &""
## Kilit nedeni (istem metni).
@export var locked_reason := ""

var state: State = State.EMPTY
## Nokta oyuncuya açıldı mı (Kingdom tarzı: yerleşim Karargâh'tan dışa doğru adım adım belirir).
## Kapalıyken nokta görünmez ve etkileşilemez. Açılınca kalıcıdır; kayıtta tutulur.
var revealed := true
## Buradaki bina yıkıldı ve yenisi kurulmadı (hiç kurulmamış noktadan ayrılır); kayıtta yalnız doğruyken durur.
var was_destroyed := false
## İnşaat işi (BUILDING) ya da geliştirme işi (BUILT iken; `is_upgrading()`).
var job: Job = null
var building: Building = null

@onready var _progress_root: Node2D = $Progress
@onready var _progress_fill: ColorRect = $Progress/Fill
@onready var _marker: Node2D = $Marker
var _progress_width := 0.0
## Kayıttan durum yüklendi mi (hazır kurulu bina yeniden kurulmasın).
var _loaded := false

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_BUILD_SITES)
	add_to_group(Const.GROUP_SAVEABLE)
	_progress_width = _progress_fill.size.x
	_refresh_visual()
	if prebuilt_level > 0:
		_spawn_prebuilt.call_deferred()

## Hazır kurulu bina (Karargâh): ertelenir, böylece `Buildings` kapsayıcısı hazır olur ve aynı karede
## gelen kayıt yüklemesi önceliklidir.
## Eski kayıt (SaveManager.apply): bu nokta kayıtta yoksa bina `legacy_prebuilt_level` seviyesinde kurulu gelir.
func on_missing_from_save() -> void:
	if legacy_prebuilt_level > 0 and state == State.EMPTY and building_data != null and is_inside_tree():
		_spawn_building(-1.0, {}, legacy_prebuilt_level)

func _spawn_prebuilt() -> void:
	if _loaded or state != State.EMPTY or building_data == null or not is_inside_tree():
		return
	_spawn_building(-1.0, {}, prebuilt_level)

func _process(delta: float) -> void:
	if debug_auto_build and job and not job.is_claimed() and (state == State.BUILDING or is_upgrading()):
		job.add_work(delta * debug_build_speed * TechManager.modifier(&"build_speed"))

# --- Etkileşim ---
## Noktayı açar ya da gizler. Kurulmuş/kurulmakta olan nokta gizlenemez.
func set_revealed(value: bool) -> void:
	revealed = value or state != State.EMPTY
	SettlementBounds.invalidate()
	visible = revealed
	_set_state(state)

func can_interact(_actor: Node) -> bool:
	# Yetersiz kaynakta da true: prompt eksiği söyler, _on_interact reddeder (`deny`).
	if building_data == null or not revealed:
		return false
	return state == State.EMPTY or (state == State.BUILT and (can_upgrade_now_or_later() or repair_wall() != null or stake_wall() != null or desk_research() != null))

func get_prompt() -> String:
	if building_data == null:
		return "?"
	match state:
		State.BUILDING:
			return tr("%s inşa ediliyor (%%%d)") % [tr(building_data.display_name), int(job.ratio() * 100.0) if job else 0]
		State.BUILT:
			return _upgrade_prompt()
	if needs_hq():
		return tr("%s: önce Karargâh'ı kur") % tr(building_data.display_name)
	if is_locked():
		return tr("%s kilitli: %s") % [tr(building_data.display_name), tr(locked_reason) if locked_reason != "" else tr("hikâyede ilerle")]
	if not building_data.prerequisite_met(get_tree()):
		return tr("%s: %s gerekli") % [tr(building_data.display_name), tr(building_data.prerequisite.display_name)]
	if not building_data.research_met(get_tree()):
		return tr("%s: %s araştırması gerekli") % [tr(building_data.display_name), ResearchManager.title_of(get_tree(), building_data.required_research)]
	var missing := building_data.missing_resources()
	if not missing.is_empty():
		return tr("%s: %s eksik") % [tr(building_data.display_name), BuildingData.format_cost(missing)]
	return tr("İnşa et: %s (%s)") % [tr(building_data.display_name), BuildingData.format_cost(building_data.cost)]

## Kuruluş ya da sonraki seviyenin bedeli; kilitliyken (Karargâh, hikâye, ön şart, araştırma) boş.
func pay_cost(_actor: Node) -> Dictionary:
	if building_data == null or not revealed:
		return {}
	if state == State.EMPTY:
		return {} if _is_blocked() else typed_cost(building_data.cost)
	var broken := repair_wall()
	if broken != null:
		return RepairManager.find(get_tree()).big_repair_cost(broken)
	var w := stake_wall()
	if w != null:
		return w.stake_cost()
	var r := desk_research()
	if r != null:
		return typed_cost(r.cost)
	var ld := next_level_data()
	return typed_cost(ld.cost) if ld != null and not is_upgrading() and _upgrade_researched(ld) else {}

func get_title() -> String:
	var title := tr(building_data.display_name)
	var broken := repair_wall()
	if broken != null:
		return tr("Duvarı onar (canı %%%d)") % roundi(broken.health.health / broken.health.max_health * 100.0)
	var w := stake_wall()
	if w != null:
		var stakes := tr("Kazık çak (%d/%d)") % [w.stake_rows() + 1, Wall.max_rows()]
		if w.repair_paid:
			return tr("Onarılıyor (canı %%%d). %s") % [roundi(w.health.health / w.health.max_health * 100.0), stakes]
		var rm := RepairManager.find(get_tree())
		if rm != null and not DayNightManager.is_night() and rm.needs_approval(w):
			return tr("Onarım için %s eksik. %s") % [BuildingData.format_cost(building_data.missing_resources(rm.big_repair_cost(w))), stakes]
		return stakes
	var r := desk_research()
	if r != null:
		return tr("Araştır: %s") % tr(r.title)
	if state == State.BUILT:
		title = tr("%s Sv.%d") % [title, level() + 1]
		var effect := next_level_effect()
		if effect != "":
			title += ": " + effect
	if missing_builder():
		title = tr("%s (%s gerekli)") % [title, UiStyle.role_name(building_data.builder_role)]
	return title

## Sonraki seviyenin getirisi ("can ×1.2, üretim ×1.4"); yoksa boş. Karargâh'ın asıl getirisi nüfus sınırıdır.
func next_level_effect() -> String:
	var ld := next_level_data() if state == State.BUILT else null
	if ld == null:
		return ""
	var effect := ld.effect_text()
	if building_data.id == SettlementBounds.HQ_ID:
		effect = tr("nüfus %d") % Settlement.cap_at(level() + 1) + ("" if effect == "" else ", " + effect)
	return effect

## Yükseltmede yalnız ad ve seviye; basılı tutunca yerine getirisi yazar. Hepsi yönetim ekranında da durur.
func get_short_title(paying := false) -> String:
	var w := stake_wall() if repair_wall() == null else null
	if w != null:
		return tr("Kazık çak (%d/%d)") % [w.stake_rows() + 1, Wall.max_rows()]
	if state != State.BUILT or repair_wall() != null or stake_wall() != null or desk_research() != null or next_level_data() == null:
		return get_title()
	var effect := next_level_effect()
	return effect if paying and effect != "" else tr("%s Sv.%d") % [tr(building_data.display_name), level() + 1]

## Çevirisi içerik dosyasındadır (`en_content.po`).
const HQ_NAME := "Karargâh"

## Bedel istenmeyen noktada kısa istem: kurulurken yalnız adı (ilerlemeyi çubuk gösterir), kilitliyse kilit simgesinin
## yanında yalnız eksik olan.
func get_short_prompt() -> String:
	if building_data == null or not revealed:
		return get_prompt()
	if state == State.BUILDING:
		return tr(building_data.display_name)
	if state != State.EMPTY:
		return tr(building_data.display_name) if is_upgrading() else get_prompt()
	if needs_hq():
		return tr(HQ_NAME)
	if is_locked():
		return tr(locked_reason) if locked_reason != "" else tr("hikâyede ilerle")
	if not building_data.prerequisite_met(get_tree()):
		return tr(building_data.prerequisite.display_name)
	return get_prompt()

func prompt_icon() -> StringName:
	return LOCK if building_data != null and revealed and state == State.EMPTY and (needs_hq() or is_locked() or is_gated()) else &""

func locked_research() -> String:
	if building_data == null or not revealed or not is_inside_tree():
		return ""
	if state == State.EMPTY:
		if needs_hq() or is_locked() or not building_data.prerequisite_met(get_tree()) or building_data.research_met(get_tree()):
			return ""
		return ResearchManager.title_of(get_tree(), building_data.required_research)
	if state != State.BUILT or repair_wall() != null or stake_wall() != null or desk_research() != null or is_upgrading():
		return ""
	var ld := next_level_data()
	return "" if ld == null or _upgrade_researched(ld) else ResearchManager.title_of(get_tree(), ld.required_research)

## İnşaatı yapacak özel rol (mühendis) yerleşimde yok mu: ödenir ama kimse kurmaz, ödemeden önce söylenir.
func missing_builder() -> bool:
	if building_data == null or building_data.builder_role == &"" or not is_inside_tree():
		return false
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager
	return um != null and um.get_units(building_data.builder_role).is_empty()

## Görünen ilerleme çubuğunun (ve üstündeki "işçi yok" simgesinin) dünyadaki yeri; yoksa alansız.
func progress_rect() -> Rect2:
	var bar := get_node_or_null("Progress") as Node2D
	if bar == null or not bar.is_visible_in_tree():
		return Rect2()
	var r := Rect2(bar.global_position - Vector2(16, 2), Vector2(32, 4))
	var no_worker := bar.get_node_or_null("NoWorkerSign") as Node2D
	return r.grow_side(SIDE_TOP, 26.0) if no_worker != null and no_worker.visible else r

## Görünen görev işaretinin (inip kalkma payıyla) dünyadaki yeri; yoksa alansız.
func goal_mark_rect() -> Rect2:
	var mark := get_node_or_null("GoalMark") as Node2D
	if mark == null or not mark.is_visible_in_tree():
		return Rect2()
	return Rect2(global_position + Vector2(-10.0, float(mark.get("base_y")) - 16.0), Vector2(20, 22))

func top_y() -> float:
	return VisualKit.top_y(building) if state == State.BUILT and is_instance_valid(building) else super.top_y()

func _is_blocked() -> bool:
	return is_locked() or is_gated()

## Hikâye, araştırma ya da ön şart (başka bina) kilidinde mi: nokta soluk ve kilit simgeli durur, zincirde
## arkasındakini bekletmez (`test_map.gd`).
func is_gated() -> bool:
	return building_data != null and ((required_flag != &"" and not StoryState.has_flag(required_flag))
			or not building_data.prerequisite_met(get_tree()) or not building_data.research_met(get_tree()))

## Büyük onarımı onay bekleyen duvar (`RepairManager.needs_approval`), yoksa null. Yükseltmeden ve kazıktan önce gelir;
## odun yetmiyorsa kazığa yer verir. Gece sunulmaz: onarım gündüz yapılır.
func repair_wall() -> Wall:
	var w := building as Wall if state == State.BUILT and is_instance_valid(building) else null
	var rm := RepairManager.find(get_tree()) if w != null and is_inside_tree() else null
	if rm == null or DayNightManager.is_night() or not rm.needs_approval(w):
		return null
	return w if ResourceManager.can_afford(rm.big_repair_cost(w)) or stake_wall() == null else null

## Şu an kazık çakılabilecek duvar (yoksa null). Yükseltme önce gelir: karşılanabiliyorsa ya da ana görev onu
## istiyorsa kazık sunulmaz. Yiyecek yetmiyorsa da yükseltmenin bedeli görünür.
func stake_wall() -> Wall:
	var w := building as Wall if state == State.BUILT and is_instance_valid(building) else null
	if w == null or is_upgrading() or not w.can_stake() or not ResourceManager.can_afford(w.stake_cost()) or can_upgrade():
		return null
	var qm := QuestManager.find(get_tree())
	return null if qm != null and qm.wants_upgrade(building_data.id) and next_level_data() != null else w

## Kurulu Araştırma Masası'nın önünde ödenecek araştırma: balondaki seçim ya da ilk öneri (`ResearchManager.desk_choice`).
## Açık araştırma yokken ve araştırma sürerken null.
func desk_research() -> ResearchData:
	if state != State.BUILT or not is_instance_valid(building) or not building is ResearchDesk:
		return null
	var rm := ResearchManager.find(get_tree())
	return rm.desk_choice() if rm != null else null

func _upgrade_researched(ld: BuildingLevel) -> bool:
	return ld.required_research == &"" or ResearchManager.is_research_done(get_tree(), ld.required_research)

func _on_interact(_actor: Node) -> void:
	if building_data == null:
		return
	if state == State.BUILT:
		var r := desk_research()
		if r != null:
			if not ResearchManager.find(get_tree()).start(r.id):
				deny()
			return
		var broken := repair_wall()
		if broken != null:
			if not RepairManager.find(get_tree()).approve(broken):
				deny()
			return
		var w := stake_wall()
		if not (w.order_stakes() if w != null else start_upgrade()):
			deny()
		return
	if state != State.EMPTY:
		return
	if _is_blocked() or not ResourceManager.spend(building_data.cost):
		deny()
		return
	_start_job(0.0)
	UnitManager.staff(get_tree(), job)
	EventBus.construction_started.emit(self)

## Kilit: hikâye bayrağı (`required_flag`) konmadıysa ya da Karargâh şartı sağlanmadıysa true.
func is_locked() -> bool:
	return not revealed or needs_hq() or (required_flag != &"" and not StoryState.has_flag(required_flag))

## Karargâh şartı: `requires_hq` açıkken yerleşimde Karargâh yoksa true (Karargâh'ın kendisi hariç).
func needs_hq() -> bool:
	return requires_hq and building_data != null and building_data.id != "headquarters" and Settlement.hq_level <= 0

# --- Geliştirme (GDD 8.3) ---
## Bina seviyesi (bina yoksa 0).
func level() -> int:
	return building.level if is_instance_valid(building) else 0

func is_upgrading() -> bool:
	return state == State.BUILT and job != null

## Ödenmiş inşaat ya da geliştirme işçi bekliyor mu ("işçi yok" simgesi; BuildSiteVisual).
func needs_worker() -> bool:
	return job != null and not job.is_claimed() and not debug_auto_build and (state == State.BUILDING or is_upgrading())

## Bir sonraki seviyenin verisi (yoksa null).
func next_level_data() -> BuildingLevel:
	if state != State.BUILT or not is_instance_valid(building):
		return null
	return building_data.level_data(building.level + 1)

## Geliştirme etkileşimi gösterilsin mi (sonraki seviye var ve şu an geliştirilmiyor).
func can_upgrade_now_or_later() -> bool:
	return not is_upgrading() and next_level_data() != null

## Şu an geliştirilebilir mi: sonraki seviye var, araştırma şartı ve kaynak yeterli.
func can_upgrade() -> bool:
	return has_open_upgrade() and ResourceManager.can_afford(next_level_data().cost)

## Kaynak dışında geliştirmeye engel yok mu: sonraki seviye var, sürmüyor, araştırması tamam.
func has_open_upgrade() -> bool:
	var ld := next_level_data()
	return ld != null and not is_upgrading() and _upgrade_researched(ld)

## Geliştirmeyi başlatır (maliyeti öder, BUILD işi ilan eder). Olmadıysa false.
func start_upgrade() -> bool:
	if not can_upgrade():
		return false
	var ld := next_level_data()
	if not ResourceManager.spend(ld.cost):
		return false
	_start_upgrade_job(ld, 0.0)
	UnitManager.staff(get_tree(), job)
	EventBus.construction_started.emit(self)
	return true

func _upgrade_prompt() -> String:
	var broken := repair_wall()
	if broken != null:
		var wood := RepairManager.find(get_tree()).big_repair_cost(broken)
		var short := building_data.missing_resources(wood)
		return tr("Duvarı onar: %s eksik") % BuildingData.format_cost(short) if not short.is_empty() else tr("Duvarı onar (%s)") % BuildingData.format_cost(wood)
	var w := stake_wall()
	if w != null:
		return tr("Kazık çak (%s)") % BuildingData.format_cost(w.stake_cost())
	var r := desk_research()
	if r != null:
		var lack := building_data.missing_resources(r.cost)
		if not lack.is_empty():
			return tr("%s: %s eksik") % [tr(r.title), BuildingData.format_cost(lack)]
		return "%s (%s)" % [tr("Araştır: %s") % tr(r.title), BuildingData.format_cost(r.cost)]
	if is_upgrading():
		return tr("%s geliştiriliyor (%%%d)") % [tr(building_data.display_name), int(job.ratio() * 100.0)]
	var ld := next_level_data()
	if ld == null:
		return tr(building_data.display_name)
	var target := building.level + 1
	if not _upgrade_researched(ld):
		return tr("%s Sv.%d: %s araştırması gerekli") % [tr(building_data.display_name), target, ResearchManager.title_of(get_tree(), ld.required_research)]
	var missing := building_data.missing_resources(ld.cost)
	if not missing.is_empty():
		return tr("%s Sv.%d: %s eksik") % [tr(building_data.display_name), target, BuildingData.format_cost(missing)]
	return tr("Geliştir: %s Sv.%d (%s)") % [tr(building_data.display_name), target, BuildingData.format_cost(ld.cost)]

func _start_upgrade_job(ld: BuildingLevel, work_done: float) -> void:
	job = Job.new(Job.Type.BUILD, self, ld.work_required)
	job.work_done = clampf(work_done, 0.0, job.work_required)
	job.required_role = building_data.builder_role
	job.max_workers = building_data.max_builders
	job.progressed.connect(_on_job_progressed)
	job.completed.connect(_on_upgrade_completed)
	job.cancelled.connect(_on_upgrade_cancelled)
	_set_state(State.BUILT)
	JobBoard.post(job)

func _on_upgrade_completed(_j: Job) -> void:
	_disconnect_job()
	if is_instance_valid(building):
		building.set_level(building.level + 1)
		EventBus.building_upgraded.emit(building, building.level)
	_set_state(State.BUILT)

## Geliştirme iptal edilirse (JobBoard.cancel, bina yıkılması) maliyet iade edilir (KARARLAR #6).
func _on_upgrade_cancelled(_j: Job) -> void:
	_disconnect_job()
	var ld := next_level_data()
	if ld != null:
		_refund(ld.cost)
	_refresh_visual()

# --- İnşaat ---
func _start_job(work_done: float) -> void:
	job = Job.new(Job.Type.BUILD, self, building_data.work_required)
	job.work_done = clampf(work_done, 0.0, job.work_required)
	job.required_role = building_data.builder_role
	job.max_workers = building_data.max_builders
	job.progressed.connect(_on_job_progressed)
	job.completed.connect(_on_job_completed)
	job.cancelled.connect(_on_job_cancelled)
	_set_state(State.BUILDING)
	JobBoard.post(job)

func _on_job_progressed(_j: Job, _ratio: float) -> void:
	_refresh_visual()

func _on_job_completed(_j: Job) -> void:
	job = null
	_spawn_building(-1.0)
	EventBus.building_completed.emit(building)

## İş panodan iptal edilirse (JobBoard.cancel) maliyet iade edilir ve nokta boşalır.
func _on_job_cancelled(_j: Job) -> void:
	_disconnect_job()
	_refund_cost()
	_set_state(State.EMPTY)

func _refund_cost() -> void:
	_refund(building_data.cost)

func _refund(c: Dictionary) -> void:
	for type in c:
		ResourceManager.add(StringName(type), int(c[type]))

## health < 0: tam can. state: binanın kendi kayıt verisi (üretim ilerlemesi vb.).
## health_ratio >= 0 ise can, azami canın bu oranı olarak kurulur (seviye/teknoloji değişse de doğru kalır).
func _spawn_building(health: float, building_state: Dictionary = {}, p_level := 1, health_ratio := -1.0) -> void:
	building = building_data.scene.instantiate() as Building
	building.setup(building_data, self, p_level)
	was_destroyed = false
	if building is ProductionBuilding:
		building.debug_auto_produce = debug_auto_produce
		building.debug_produce_speed = debug_produce_speed
	building.name = "%s_%s" % [building_data.id, get_save_id().replace(":", "_")]
	_buildings_container().add_child(building)
	building.global_position = global_position
	if health_ratio >= 0.0:
		building.health.set_health(building.health.max_health * health_ratio)
	elif health >= 0.0:
		building.health.set_health(health)
	if not building_state.is_empty() and building.has_method("apply_state_data"):
		building.apply_state_data(building_state)
	building.destroyed.connect(_on_building_destroyed)
	_set_state(State.BUILT)

func _on_building_destroyed(_b: Building) -> void:
	if is_upgrading():
		var j := job
		JobBoard.cancel(j)  # _on_upgrade_cancelled maliyeti iade eder (bina henüz geçerli).
	_disconnect_job()
	building = null
	was_destroyed = true
	_set_state(State.EMPTY)

func _buildings_container() -> Node:
	var scene := get_tree().current_scene
	if scene:
		var c := scene.get_node_or_null("Buildings")
		if c:
			return c
	return get_parent()

func _disconnect_job() -> void:
	if job == null:
		return
	if job.progressed.is_connected(_on_job_progressed):
		job.progressed.disconnect(_on_job_progressed)
	for pair in [[job.completed, _on_job_completed], [job.completed, _on_upgrade_completed],
			[job.cancelled, _on_job_cancelled], [job.cancelled, _on_upgrade_cancelled]]:
		if (pair[0] as Signal).is_connected(pair[1]):
			(pair[0] as Signal).disconnect(pair[1])
	job = null

func _set_state(s: State) -> void:
	state = s
	SettlementBounds.invalidate()
	# Boşken ve geliştirilebilir binayla oyuncunun etkileşim alanında görünür.
	if s != State.EMPTY and not revealed:
		revealed = true
		visible = true
	set_deferred("monitorable", revealed and (s == State.EMPTY or (s == State.BUILT and building_data != null and (building_data.max_level() > 1 or building is ResearchDesk))))
	_refresh_visual()

func _refresh_visual() -> void:
	if not is_node_ready():
		return
	_progress_root.visible = state == State.BUILDING or is_upgrading()
	_marker.visible = state != State.BUILT
	if job:
		_progress_fill.size.x = _progress_width * job.ratio()

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "build_site:" + (site_id if site_id != "" else String(name))

func get_save_data() -> Dictionary:
	var d := {"state": int(state), "revealed": revealed}
	if state == State.BUILDING and job:
		d["work_done"] = job.work_done
	elif state == State.EMPTY and was_destroyed:
		d["was_destroyed"] = true
	elif state == State.BUILT and is_instance_valid(building):
		d["health"] = building.health.health
		d["health_ratio"] = building.health.health / building.health.max_health if building.health.max_health > 0.0 else 1.0
		d["level"] = building.level
		if is_upgrading():
			d["upgrade_work"] = job.work_done
		if building.has_method("get_state_data"):
			d["building"] = building.get_state_data()
	return d

func load_save_data(data: Dictionary) -> void:
	_loaded = true
	_clear()
	# Eski kayıtta alan yok: nokta açık sayılır.
	revealed = bool(data.get("revealed", true))
	visible = revealed
	was_destroyed = bool(data.get("was_destroyed", false))
	match int(data.get("state", State.EMPTY)):
		State.BUILDING:
			_start_job(float(data.get("work_done", 0.0)))
		State.BUILT:
			var bs: Variant = data.get("building", {})
			_spawn_building(float(data.get("health", building_data.max_health)), bs if bs is Dictionary else {},
					int(data.get("level", 1)), float(data.get("health_ratio", -1.0)))
			if data.has("upgrade_work"):
				var ld := next_level_data()
				if ld != null:
					_start_upgrade_job(ld, float(data["upgrade_work"]))
		_:
			_set_state(State.EMPTY)

## Mevcut işi ve binayı kaynak iadesi/sinyal olmadan kaldırır.
func _clear() -> void:
	if job:
		var j := job
		_disconnect_job()
		JobBoard.cancel(j)
	if is_instance_valid(building):
		if building.destroyed.is_connected(_on_building_destroyed):
			building.destroyed.disconnect(_on_building_destroyed)
		building.queue_free()
	building = null
	_set_state(State.EMPTY)

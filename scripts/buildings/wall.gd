class_name Wall
extends Building
## Savunma duvarı. Yükseltmenin yanında küçük bir harcaması vardır: kazık (KARARLAR 97). Bedeli ödenince
## duvarın önüne hemen bir sıra kazık çakılır (köylü beklemez); yakından vuran zombi yaralanır ve kazık aşınır.
## Kazık bir geceliktir: gün doğunca kalanı sökülür, ertesi akşama yeniden hazırlık yapılır.
## Yarısından çoğu yıkılan duvarın onarımı da duvarın üstünde bedeliyle onay ister (KARARLAR 110, `RepairManager`).
## Bedel ve istem `BuildSite` üzerinden çıkar. Kazık, aşınması ve ödenmiş onarım kayda girer.

const CONFIG: WallStakesConfig = preload("res://data/settlement/wall_stakes.tres")

## Kazıkların kalan vuruşu.
var stake_hits := 0
## Kazıkların çakıldığı gün; o günün gecesi bitince sökülürler.
var stake_day := 0
## Büyük onarımın bedeli ödendi; duvar tam cana dönene kadar onarım bedelsiz sürer.
var repair_paid := false
var _stakes: Stakes

## Duvarın dış yanındaki sivri kazıklar; sıra sayısı kalan vuruşa bağlıdır.
class Stakes extends Node2D:
	var rows := 0:
		set(value):
			if rows != value:
				rows = value
				queue_redraw()
	func _draw() -> void:
		for i in rows:
			var x := 9.0 + i * 6.0
			var body := PackedVector2Array([Vector2(x, 0), Vector2(x + 4, 0), Vector2(x + 11, -17), Vector2(x + 7, -14)])
			draw_colored_polygon(body, Color("6e4e34"))
			draw_line(Vector2(x + 1, 0), Vector2(x + 11, -17), Color("c9a46a"), 1.0)
			draw_line(Vector2(x + 4, 0), Vector2(x + 11, -17), Color("2b2438"), 1.0)

func _ready() -> void:
	super._ready()
	_stakes = Stakes.new()
	_stakes.name = "Stakes"
	add_child(_stakes)
	health.damaged.connect(_on_hit)
	EventBus.day_started.connect(_on_day_started)
	_refresh_stakes.call_deferred()

func stake_rows() -> int:
	return ceili(float(stake_hits) / CONFIG.hits_per_row)

## Şimdi bir sıra daha çakılabilir mi. Gece çakılmaz; her sıra günün belli bir saatinde açılır.
func can_stake() -> bool:
	if DayNightManager.is_night():
		return false
	var hours := CONFIG.rows_for(DayNightManager.day)
	var row := stake_rows()
	return row < hours.size() and DayNightManager.phase_time >= hours[row]

static func max_rows() -> int:
	return CONFIG.row_from_sec.size()

func stake_cost() -> Dictionary:
	return Interactable.typed_cost(CONFIG.cost)

## Bedeli öder ve bir sıra çakar; olmadıysa false.
func order_stakes() -> bool:
	if not can_stake() or not ResourceManager.spend(stake_cost()):
		return false
	stake_day = DayNightManager.day
	stake_hits += CONFIG.hits_per_row
	_refresh_stakes()
	Fx.effect(self, &"dust", global_position)
	return true

## Kayıt yüklenince de yayılır: aynı günün kazığı kalır.
func _on_day_started(day: int) -> void:
	if stake_hits > 0 and day != stake_day:
		stake_hits = 0
		_refresh_stakes()

func _on_hit(_amount: float, source: Node) -> void:
	var z := source as Zombie
	if stake_hits <= 0 or z == null or z.health == null or absf(z.global_position.x - global_position.x) > CONFIG.reach:
		return
	stake_hits -= 1
	_refresh_stakes()
	if z.health.health > 0.0:
		z.health.take_damage(CONFIG.damage, self)

func _refresh_stakes() -> void:
	if not is_inside_tree():
		return
	_stakes.scale.x = -1.0 if global_position.x < SettlementBounds.hq_x(get_tree()) else 1.0
	_stakes.rows = stake_rows()

# --- Kayıt (BuildSite verisinin "building" alanında) ---
func get_state_data() -> Dictionary:
	return {"stake_hits": stake_hits, "stake_day": stake_day, "repair_paid": repair_paid}

func apply_state_data(d: Dictionary) -> void:
	stake_hits = clampi(int(d.get("stake_hits", 0)), 0, max_rows() * CONFIG.hits_per_row)
	stake_day = int(d.get("stake_day", 0))
	repair_paid = bool(d.get("repair_paid", false))
	_refresh_stakes()

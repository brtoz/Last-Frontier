class_name SupplyDrop
extends Interactable
## Telsiz ikmalinin sahadaki yüzü (KARARLAR 115); Karargâh sahnesinin çocuğudur, durum `SupplyManager`'dadır.
## Karargâh'ın çatısındaki telsiz direğinin lambaları sırayla yanar (HUD'da gösterge yoktur). Dolunca bu noktada ikmal
## sandığı belirir ve basılı tutarak ödenir; lambalar o sırada kalan bekleme süresini gösterir, sönünce sandık gider.
## Yönetici yokken (tek başına kurulan Karargâh, testler) nokta gizlidir.

## Telsiz direğinin dibi (yerel; Karargâh'ın çatısı).
@export var mast_foot := Vector2(-10.0, -82.0)
## Gelen kişi sandığın bu kadar (px) yanında belirir: kazanç işaretleri (kaynak ve kişi) üst üste binmesin.
@export var person_offset := 18.0

const MAST_HEIGHT := 40.0
const LAMPS := 4
const MAST_DARK := Color("2b1f1b")
const MAST_LIGHT := Color("877b70")
const LAMP_OFF := Color("5f473a")
## Sandık çizimi (terk edilmiş deponun karesi); dosya yoksa yer tutucu çokgenler görünür.
const CRATE_TEXTURE := "res://assets/environment/supply_cache/supply_cache.png"
const CRATE_REGION := Rect2(0, 0, 48, 48)
## Bekleyen sandığın üstünde salınan ok: sandık Karargâh'ın ahşap duvarının önünde kaybolmasın.
const MARK_Y := -40.0
const MARK_BOB := 3.0

var _manager: SupplyManager
var _shown := -1.0
var _crate := false
var _support := false

@onready var _sprite: Sprite2D = $Crate
@onready var _placeholder: Node2D = $Placeholder

func _ready() -> void:
	super._ready()
	_manager = SupplyManager.find(get_tree())
	var tex := load(CRATE_TEXTURE) as Texture2D if ResourceLoader.exists(CRATE_TEXTURE) else null
	if tex != null:
		_sprite.texture = tex
		_sprite.region_enabled = true
		_sprite.region_rect = CRATE_REGION
		_sprite.centered = false
		_sprite.offset = Vector2(-CRATE_REGION.size.x * 0.5, -CRATE_REGION.size.y)
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_placeholder.visible = tex == null
	# Bırakılan kaynak sandığın üstünde simgeyle görünür (keşif sandığıyla aynı işaret, KARARLAR 114).
	EventBus.supply_delivered.connect(func(reward: Dictionary, _person: bool, _big: bool) -> void:
		if not reward.is_empty():
			GainMarker.show_loot(self, reward))
	_refresh()

func _process(_delta: float) -> void:
	_refresh()

func _refresh() -> void:
	if _manager == null:
		_manager = SupplyManager.find(get_tree())
	var waiting := _manager != null and _manager.is_waiting()
	if waiting != _crate or _shown < 0.0:
		_crate = waiting
		_sprite.visible = waiting and _sprite.texture != null
		_placeholder.visible = waiting and _sprite.texture == null
		set_deferred("monitorable", waiting)
	var support := _manager != null and _manager.has_support()
	if support != _support:
		_support = support
		queue_redraw()
	var ratio := _manager.ring_ratio() if _manager != null and _manager.is_unlocked() else 0.0
	# Direk yalnız gözle seçilecek kadar değişince yeniden çizilir.
	if waiting or absf(ratio - _shown) >= 0.01 or (ratio == 0.0) != (_shown == 0.0):
		_shown = ratio
		queue_redraw()

func is_ring_visible() -> bool:
	return _manager != null and _manager.is_unlocked()

## Büyük ikmalin gece desteği sürerken direğin tepesinden sinyal yayılır (KARARLAR 117).
func is_support_shown() -> bool:
	return _support and is_ring_visible()

## Çatıdaki telsiz direği: dört lamba ikmal yaklaştıkça alttan yukarı yanar (beklerken kalan süreyle söner), tepe
## lambası sandık beklerken yanıp söner. Halka gibi ayrı bir gösterge değil, binanın parçasıdır.
func _draw() -> void:
	if not is_ring_visible():
		return
	var waiting := _manager.is_waiting()
	var color := (UiStyle.WARN if _manager.is_big() else UiStyle.GOOD) if waiting else UiStyle.LAMP
	var foot := mast_foot
	var top := foot - Vector2(0.0, MAST_HEIGHT)
	draw_rect(Rect2(foot.x - 3.0, foot.y - 3.0, 8.0, 3.0), MAST_DARK)
	draw_rect(Rect2(top.x, top.y, 2.0, MAST_HEIGHT), MAST_DARK)
	draw_rect(Rect2(top.x, top.y, 1.0, MAST_HEIGHT), MAST_LIGHT)
	draw_rect(Rect2(top.x - 4.0, top.y + 4.0, 10.0, 1.0), MAST_DARK)
	draw_rect(Rect2(top.x - 3.0, top.y + 7.0, 8.0, 1.0), MAST_DARK)
	var lit := lamps_lit()
	for i in LAMPS:
		var at := foot + Vector2(-1.0, -7.0 - i * 5.0)
		draw_rect(Rect2(at - Vector2.ONE, Vector2(6, 5)), MAST_DARK)
		draw_rect(Rect2(at, Vector2(4, 3)), color if i < lit else LAMP_OFF)
	if _support:
		# Gece desteği sürüyor: tepeden iki yana yayılan sinyal.
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var r := 5.0 + k * 4.0
				draw_arc(top + Vector2(1, 1), r, -0.6 if s > 0.0 else PI - 0.6, 0.6 if s > 0.0 else PI + 0.6, 6, UiStyle.WARN, 1.5)
	if waiting:
		if fmod(Time.get_ticks_msec() / 1000.0, 0.9) < 0.55:
			draw_rect(Rect2(top - Vector2(1, 2), Vector2(4, 4)), color)
		var y := MARK_Y + roundf(sin(Time.get_ticks_msec() / 250.0) * MARK_BOB)
		draw_colored_polygon(PackedVector2Array([Vector2(-6, y - 9), Vector2(6, y - 9), Vector2(0, y + 2)]), MAST_DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(-4, y - 8), Vector2(4, y - 8), Vector2(0, y)]), color)

## Yanan lamba sayısı (0..4).
func lamps_lit() -> int:
	return clampi(ceili(_shown * LAMPS - 0.05), 0, LAMPS)

# --- Etkileşim ---
## Gece dövüşünde (yakında zombi) sandık seçilmez: istemi ekranı kapatmasın.
func can_interact(actor: Node) -> bool:
	return _manager != null and _manager.is_waiting() and not (actor is Player and (actor as Player).is_in_night_fight())

## Hiçbir şey bırakmayacak sandık bedel istemez (yuvalar çıkmaz); dokunulursa reddeder.
func pay_cost(_actor: Node) -> Dictionary:
	return _manager.cost() if _manager != null and not _manager.is_useless() else {}

## Bekleyen sandık şimdi ödenirse bir şey bırakır mı (liderin seçim önceliği buna bakar).
func is_worth_paying() -> bool:
	return _manager != null and _manager.is_waiting() and not _manager.is_useless()

func get_title() -> String:
	if _manager == null or not _manager.is_waiting():
		return tr("Telsiz ikmali")
	if _manager.is_big():
		return tr("Büyük ikmal: bu gece asker hasarı +%%%d") % _manager.support_percent()
	# Depoya sığan kadarı yazılır; hiçbir şey bırakmayacaksa bedel de istenmez (KARARLAR 117).
	var gain := _manager.reward()
	if gain.is_empty():
		return tr("İkmal: bir kişi") if _manager.brings_person() else tr("İkmal: depo dolu, yer açılınca öde")
	var what := BuildingData.format_cost(gain)
	return (tr("İkmal: %s ve bir kişi") if _manager.brings_person() else tr("İkmal: %s")) % what

## Dünyada büyük ikmalin yalnız adı; ne kazandıracağı basılı tutunca yazar.
func get_short_title(paying := false) -> String:
	return tr("Büyük ikmal") if _manager != null and _manager.is_waiting() and _manager.is_big() and not paying else get_title()

func get_prompt() -> String:
	var missing := {}
	var c := pay_cost(null)
	for type: StringName in c:
		var lack := int(c[type]) - ResourceManager.get_amount(type)
		if lack > 0:
			missing[type] = lack
	if not missing.is_empty():
		return tr("%s: %s eksik") % [tr("Telsiz ikmali"), BuildingData.format_cost(missing)]
	return get_title()

func top_y() -> float:
	return -34.0

func _on_interact(_actor: Node) -> void:
	if _manager == null or not _manager.pay(global_position.x + person_offset):
		deny()

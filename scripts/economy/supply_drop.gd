class_name SupplyDrop
extends Interactable
## Telsiz ikmalinin sahadaki yüzü (KARARLAR 115); Karargâh sahnesinin çocuğudur, durum `SupplyManager`'dadır.
## Karargâh'ın çatısının üstünde halka dolar (HUD'da gösterge yoktur). Dolunca bu noktada ikmal sandığı belirir ve
## basılı tutarak ödenir; halka o sırada kalan bekleme süresini gösterir ve boşalınca sandık gider.
## Yönetici yokken (tek başına kurulan Karargâh, testler) nokta gizlidir.

## Halkanın merkezi (yerel; Karargâh'ın çatısının üstü) ve ölçüleri.
@export var ring_offset := Vector2(-34.0, -106.0)
@export var ring_radius := 9.0
@export var ring_width := 3.0
## Gelen kişi sandığın bu kadar (px) yanında belirir: kazanç işaretleri (kaynak ve kişi) üst üste binmesin.
@export var person_offset := 18.0

const RING_BACK := Color(UiStyle.INK, 0.75)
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
	# Halka yalnız gözle seçilecek kadar değişince yeniden çizilir.
	if waiting or absf(ratio - _shown) >= 0.01 or (ratio == 0.0) != (_shown == 0.0):
		_shown = ratio
		queue_redraw()

func is_ring_visible() -> bool:
	return _manager != null and _manager.is_unlocked()

## Büyük ikmalin gece desteği sürerken halkanın çevresinde ikinci, ince bir halka durur (KARARLAR 117).
func is_support_shown() -> bool:
	return _support and is_ring_visible()

func _draw() -> void:
	if not is_ring_visible():
		return
	var waiting := _manager.is_waiting()
	if not _support:
		draw_circle(ring_offset, ring_radius + ring_width * 0.5 + 1.0, RING_BACK)
	if _support:
		draw_circle(ring_offset, ring_radius + ring_width * 0.5 + 4.0, RING_BACK)
		draw_arc(ring_offset, ring_radius + ring_width * 0.5 + 2.5, 0.0, TAU, 32, UiStyle.WARN, 1.5)
	draw_arc(ring_offset, ring_radius, 0.0, TAU, 32, UiStyle.STONE_MID, ring_width)
	var color := (UiStyle.WARN if _manager.is_big() else UiStyle.GOOD) if waiting else UiStyle.LAMP
	if _shown > 0.0:
		draw_arc(ring_offset, ring_radius, -PI * 0.5, -PI * 0.5 + TAU * _shown, 32, color, ring_width)
	var icon := UiIcons.resource_icon(Const.RES_WOOD if waiting and _manager.is_big() else Const.RES_METAL)
	if icon != null:
		var s := Vector2(10, 10)
		draw_texture_rect(icon, Rect2(ring_offset - s * 0.5, s), false, Color(1, 1, 1, 1.0 if waiting else 0.6))
	if waiting:
		var y := MARK_Y + roundf(sin(Time.get_ticks_msec() / 250.0) * MARK_BOB)
		var mark := PackedVector2Array([Vector2(-6, y - 7), Vector2(6, y - 7), Vector2(0, y)])
		draw_colored_polygon(PackedVector2Array([Vector2(-8, y - 8), Vector2(8, y - 8), Vector2(0, y + 2)]), UiStyle.INK)
		draw_colored_polygon(mark, color)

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

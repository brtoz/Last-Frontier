class_name SupplyCache
extends Interactable
## Terk edilmiş depo (GDD 7.2): bir kez aranır, birkaç kaynak türünü birden verir.
## Miktarlar bulunduğu bölgenin kaynak çarpanıyla (RegionData.resource_multiplier) ölçeklenir.
## Arandıktan sonra silinmez: boş görünür ve etkileşime kapanır (kayıt geri yükleyebilsin).

## İçerik: {"food": 4, "medicine": 2}
@export var contents: Dictionary = {}
## Görünen ad, ör. "Terk edilmiş market".
@export var display_name := "Terk edilmiş depo"  # i18n
## Kayıt kimliği; boşsa düğüm adı kullanılır. Haritada benzersiz olmalı.
@export var cache_id := ""

var opened := false

@onready var _full: Node2D = get_node_or_null("Full") as Node2D
@onready var _empty: Node2D = get_node_or_null("Empty") as Node2D

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_SAVEABLE)
	_refresh()

func can_interact(_actor: Node) -> bool:
	return not opened

func get_prompt() -> String:
	return tr(display_name) if opened else tr("Ara: %s") % tr(display_name)

## Aranınca verilecek miktarlar (bölge çarpanı uygulanmış).
func loot() -> Dictionary:
	var mult := _multiplier()
	var out := {}
	for type in contents:
		var n := maxi(1, roundi(float(contents[type]) * mult))
		out[StringName(type)] = n
	return out

func _on_interact(_actor: Node) -> void:
	if opened:
		return
	# Bildirilen miktar, depo kapasitesi kestikten sonra gerçekten eklenendir (dolu türde 0).
	var got := {}
	var want := loot()
	for type in want:
		var before := ResourceManager.get_amount(type)
		ResourceManager.add(type, int(want[type]))
		got[type] = ResourceManager.get_amount(type) - before
	opened = true
	_refresh()
	EventBus.cache_opened.emit(self, got)

func _multiplier() -> float:
	if not is_inside_tree():
		return 1.0
	var r := RegionManager.region_at(global_position.x)
	if r == null:
		return 1.0
	var data := RegionData.for_id(r.id)
	return data.resource_multiplier if data else 1.0

func _refresh() -> void:
	set_deferred("monitorable", not opened)
	if _full:
		_full.visible = not opened
	if _empty:
		_empty.visible = opened

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "cache:" + (cache_id if cache_id != "" else String(name))

func get_save_data() -> Dictionary:
	return {"opened": opened}

func load_save_data(data: Dictionary) -> void:
	opened = bool(data.get("opened", false))
	_refresh()

class_name SupplyCache
extends Interactable
## Terk edilmiş depo (GDD 7.2): bir kez aranır, birkaç kaynak türünü birden verir.
## Miktarlar bulunduğu bölgenin kaynak çarpanıyla (RegionData.resource_multiplier) ölçeklenir.
## Arandıktan sonra silinmez: boş görünür ve etkileşime kapanır (kayıt geri yükleyebilsin).
## Yerleşime bağlanma (KARARLAR 114): verilenler çantayı atlayıp doğrudan depoya girer ve sandığın üstünde simgeyle
## görünür (`GainMarker`). Depoya sığmayan kısım yitmez, sandıkta kalır (`left`): yer açılınca yeniden aranır. Hiçbir şey
## sığmıyorsa sandık açılmaz, istem nedenini söyler.

## İçerik: {"food": 4, "medicine": 2}
@export var contents: Dictionary = {}
## Görünen ad, ör. "Terk edilmiş market".
@export var display_name := "Terk edilmiş depo"  # i18n
## Kayıt kimliği; boşsa düğüm adı kullanılır. Haritada benzersiz olmalı.
@export var cache_id := ""

## Bulunduğu yere uyan kılıf (`tools/art/ortam/sandik.py`: tahta, kasa, ecza, celik, lab, asker, pas); boş: eski sandık.
@export var look := &""

var opened := false
## Bir kez aranmış ama depoya sığmayanlar içinde kalmış sandıkta kalanlar ({tür: miktar}); aranmamışta boş.
var left: Dictionary = {}

@onready var _full: Node2D = get_node_or_null("Full") as Node2D
@onready var _empty: Node2D = get_node_or_null("Empty") as Node2D

## Kılıf, çizim bileşeni kendi karesini yüklemeden önce seçilir.
func _enter_tree() -> void:
	var vis := get_node_or_null("VisualComponent") as VisualComponent
	if look != &"" and vis != null and not vis.has_frames():
		vis.frames_path = "res://assets/environment/supply_cache/%s_frames.tres" % look

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_SAVEABLE)
	_refresh()

func can_interact(_actor: Node) -> bool:
	return not opened

func get_prompt() -> String:
	if opened:
		return tr(display_name)
	if not _fits_any():
		return tr("Depo dolu: %s sandıkta bekliyor") % BuildingData.format_cost(loot())
	return (tr("Kalanı al: %s") if not left.is_empty() else tr("Ara: %s")) % tr(display_name)

## Sandıkta (hâlâ) `type` var mı.
func holds(type: StringName) -> bool:
	return not opened and loot().has(type)

## Aranınca verilecek miktarlar (bölge çarpanı uygulanmış); yarım kalmış sandıkta kalanlar.
func loot() -> Dictionary:
	if not left.is_empty():
		return left.duplicate()
	var mult := _multiplier()
	var out := {}
	for type in contents:
		var n := maxi(1, roundi(float(contents[type]) * mult))
		out[StringName(type)] = n
	return out

func _on_interact(_actor: Node) -> void:
	if opened:
		return
	if not _fits_any():
		deny()
		return
	# Bildirilen miktar, depo kapasitesi kestikten sonra gerçekten eklenendir (dolu türde 0); sığmayan sandıkta kalır.
	var got := {}
	var want := loot()
	var rest := {}
	for type: StringName in want:
		var before := ResourceManager.get_amount(type)
		ResourceManager.add(type, int(want[type]))
		got[type] = ResourceManager.get_amount(type) - before
		if int(got[type]) < int(want[type]):
			rest[type] = int(want[type]) - int(got[type])
	left = rest
	opened = left.is_empty()
	_refresh()
	GainMarker.show_loot(self, got)
	EventBus.cache_opened.emit(self, got)

## İçindekilerden en az bir birim depoya sığar mı.
func _fits_any() -> bool:
	var want := loot()
	for type: StringName in want:
		if ResourceManager.free_space(type) != 0:
			return true
	return want.is_empty()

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
	var d := {"opened": opened}
	if not left.is_empty():
		var rest := {}
		for type: StringName in left:
			rest[String(type)] = int(left[type])
		d["left"] = rest
	return d

## Eski kayıtta `left` yok: sandık ya tam dolu ya da boştur.
func load_save_data(data: Dictionary) -> void:
	opened = bool(data.get("opened", false))
	left = {}
	var rest: Variant = data.get("left")
	if rest is Dictionary and not opened:
		for k: Variant in rest:
			if int(rest[k]) > 0:
				left[StringName(String(k))] = int(rest[k])
	_refresh()

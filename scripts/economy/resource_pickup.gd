class_name ResourcePickup
extends Interactable
## Haritadan toplanan kaynak (GDD 7.2). Her etkileşimde `amount` kadar kaynak verir;
## `uses` biter ise gizlenir ve etkileşime kapanır (kayıt için düğüm silinmez).
## A3 (KARARLAR 59): toplanan kaynak stoğa değil oyuncunun çantasına (PlayerBag) girer; yerleşime
## dönünce depoya geçer. Çanta doluyken toplanamaz, istem "Çanta dolu" olur (nesne seçili kalır ki istem
## görünsün). Çantaya kısmen sığarsa sığan kısım alınır, kalan bu kullanımda bekler (`taken`).
## Çantası olmayan bir aktör (test, eski çağrılar) doğrudan stoğa ekler.

@export_enum("wood", "metal") var resource_type: String = "wood"
## Bir etkileşimde verilen miktar.
@export var amount := 2
## Kaç kez toplanabileceği.
@export var uses := 3
## Kayıt kimliği; boşsa düğüm adı kullanılır.
@export var pickup_id := ""

var remaining := 0
## Şu anki kullanımdan çantaya alınmış kısım (0..amount-1).
var taken := 0

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_SAVEABLE)
	remaining = uses
	_refresh()

func can_interact(_actor: Node) -> bool:
	return remaining > 0

func get_prompt() -> String:
	var bag := _player_bag()
	if bag != null and bag.is_full():
		return tr("Çanta dolu")
	return tr("Topla: %d %s") % [left_in_use(), tr(BuildingData.RESOURCE_NAMES.get(StringName(resource_type), resource_type))]

## Bu kullanımda kalan miktar.
func left_in_use() -> int:
	return maxi(amount - taken, 0)

func _on_interact(actor: Node) -> void:
	var type := StringName(resource_type)
	var want := left_in_use()
	var bag := PlayerBag.of(actor)
	var got := want
	if bag != null:
		got = bag.add(type, want)
		if got <= 0:
			return
	else:
		ResourceManager.add(type, want)
	AudioManager.play_sfx(StringName("sfx_gather_" + resource_type), global_position)
	taken += got
	if taken >= amount:
		taken = 0
		remaining -= 1
	_refresh()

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
	visible = remaining > 0
	set_deferred("monitorable", remaining > 0)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "pickup:" + (pickup_id if pickup_id != "" else String(name))

func get_save_data() -> Dictionary:
	return {"remaining": remaining, "taken": taken}

func load_save_data(data: Dictionary) -> void:
	remaining = clampi(int(data.get("remaining", uses)), 0, uses)
	taken = clampi(int(data.get("taken", 0)), 0, maxi(amount - 1, 0))
	_refresh()

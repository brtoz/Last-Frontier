class_name ResourcePickup
extends Interactable
## Haritadan toplanan kaynak (GDD 7.2). Her etkileşimde `amount` kadar kaynak verir;
## `uses` biter ise gizlenir ve etkileşime kapanır (kayıt için düğüm silinmez).

@export_enum("wood", "metal") var resource_type: String = "wood"
## Bir etkileşimde verilen miktar.
@export var amount := 2
## Kaç kez toplanabileceği.
@export var uses := 3
## Kayıt kimliği; boşsa düğüm adı kullanılır.
@export var pickup_id := ""

var remaining := 0

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_SAVEABLE)
	remaining = uses
	_refresh()

func can_interact(_actor: Node) -> bool:
	return remaining > 0

func get_prompt() -> String:
	return tr("Topla: %d %s") % [amount, tr(BuildingData.RESOURCE_NAMES.get(StringName(resource_type), resource_type))]

func _on_interact(_actor: Node) -> void:
	ResourceManager.add(StringName(resource_type), amount)
	AudioManager.play_sfx(StringName("sfx_gather_" + resource_type), global_position)
	remaining -= 1
	_refresh()

func is_depleted() -> bool:
	return remaining <= 0

func _refresh() -> void:
	visible = remaining > 0
	set_deferred("monitorable", remaining > 0)

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "pickup:" + (pickup_id if pickup_id != "" else String(name))

func get_save_data() -> Dictionary:
	return {"remaining": remaining}

func load_save_data(data: Dictionary) -> void:
	remaining = clampi(int(data.get("remaining", uses)), 0, uses)
	_refresh()

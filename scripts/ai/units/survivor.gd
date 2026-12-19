class_name Survivor
extends Interactable
## Kurtarılmayı bekleyen hayatta kalan (GDD 2, adım 4). Oyuncu etkileşince ("Kurtar") UnitManager
## onu işçi olarak yerleşime katar. Kurtarılmadan önce `units` grubunda değildir, canı yoktur:
## zombiler saldırmaz. Kurtarılınca silinmez, gizlenir (kayıt durumu geri yükleyebilsin).

const GROUP := &"survivors"

## Kayıt kimliği; boşsa düğüm adı kullanılır. Haritada benzersiz olmalı.
@export var survivor_id := ""
## Kurtarılınca katılacağı rol (KARARLAR #18: doktor ve mühendis adayları bölgelerde bulunur).
## J, doktor ve mühendis davranışını yazana kadar bu roller işçi gibi davranır.
@export var role: StringName = Const.ROLE_WORKER

var rescued := false

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	set_rescued(rescued)

func get_survivor_id() -> String:
	return survivor_id if survivor_id != "" else String(name)

func can_interact(_actor: Node) -> bool:
	return not rescued and _manager() != null

## A2 (KARARLAR 63): hikâye karakteri mi? Hikâye karakterleri nüfus sınırını aşar (StorySurvivor true döner).
func is_story_character() -> bool:
	return false

## A2: nüfus sınırı doluysa normal hayatta kalan kurtarılamaz.
func has_room() -> bool:
	return Settlement.can_accept_survivor(is_story_character())

func get_prompt() -> String:
	if not rescued and not has_room():
		return tr("Yer yok: Karargâh'ı geliştir")
	return super.get_prompt()

func _on_interact(_actor: Node) -> void:
	if not has_room():
		return
	var m := _manager()
	if m:
		m.rescue(self)

## Kurtarılmış/kurtarılmamış görünümü (kayıt yüklemesi de bunu kullanır).
func set_rescued(value: bool) -> void:
	rescued = value
	visible = not value
	set_deferred("monitorable", not value)

func _manager() -> UnitManager:
	if not is_inside_tree():
		return null
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) as UnitManager

## Sahnedeki bütün hayatta kalanlar.
static func all(tree: SceneTree) -> Array[Survivor]:
	var out: Array[Survivor] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is Survivor:
			out.append(n)
	return out

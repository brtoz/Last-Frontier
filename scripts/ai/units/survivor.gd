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
## İşe alma bedeli, ör. {"food": 2}. Boşsa bedelsiz kurtarılır (hikâye karakterleri, sabit kişiler).
## Kamplarda bekleyen işçiler (SurvivorCamp) bedelle işe alınır.
@export var recruit_cost: Dictionary = {}

## Yerleşimden kampa kaçan kişi (KARARLAR 109): geri çağrılınca eski rolüyle döner, yeni kurtarılmış sayılmaz.
var returning := false
var rescued := false
## Gece çadırda (SurvivorCamp): etkileşilemez.
var sheltered := false

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	set_rescued(rescued)

func get_survivor_id() -> String:
	return survivor_id if survivor_id != "" else String(name)

func can_interact(_actor: Node) -> bool:
	return not rescued and not sheltered and _manager() != null

## A2 (KARARLAR 63): hikâye karakteri mi? Hikâye karakterleri nüfus sınırını aşar (StorySurvivor true döner).
func is_story_character() -> bool:
	return false

## A2: nüfus sınırı doluysa normal hayatta kalan kurtarılamaz. Etkin görevin istediği kişi sınırı aşar
## (yoksa dolu yerleşimde görev kilitlenir).
func has_room() -> bool:
	return Settlement.can_accept_survivor(is_story_character() or _is_quest_target())

func _is_quest_target() -> bool:
	var qm := QuestManager.find(get_tree()) if is_inside_tree() else null
	return qm != null and qm.wants_survivor(get_survivor_id())

## Keşifte bulunan sıradan kişi, yerleşimde yer yokken yerleşimin kampına yollanabilir mi (KARARLAR 114)? Kamptaki,
## hikâye karakteri ve bir görevin adıyla istediği kişi yollanmaz (görev onu yerleşimde arar).
func can_send_to_camp() -> bool:
	if rescued or has_room() or not recruit_cost.is_empty() or is_story_character() or not is_inside_tree():
		return false
	var qm := QuestManager.find(get_tree())
	if qm != null and qm.names_survivor(get_survivor_id()):
		return false
	return SurvivorCamp.refuge_for(get_tree(), global_position.x) != null

func get_prompt() -> String:
	if can_send_to_camp():
		return tr("Yer yok: kampa yolla")
	if not rescued and not has_room():
		return tr("Yer yok: Karargâh'ı geliştir")
	if recruit_cost.is_empty():
		return super.get_prompt()
	var missing := missing_cost()
	if not missing.is_empty():
		return (tr("Geri çağır: %s eksik") if returning else tr("İşe al: %s eksik")) % BuildingData.format_cost(missing)
	return (tr("Geri çağır (%s)") if returning else tr("İşe al (%s)")) % BuildingData.format_cost(recruit_cost)

## İşe alma bedelinden eksik kalan kaynaklar.
func missing_cost() -> Dictionary:
	var out := {}
	for type in recruit_cost:
		var lack := int(recruit_cost[type]) - ResourceManager.get_amount(StringName(type))
		if lack > 0:
			out[type] = lack
	return out

func pay_cost(_actor: Node) -> Dictionary:
	return typed_cost(recruit_cost) if has_room() else {}

func get_title() -> String:
	if can_send_to_camp():
		return tr("Yer yok: kampa yolla")
	if returning:
		return tr("Geri çağır: %s") % UiStyle.role_name(role)
	return tr("İşe al") if role == Const.ROLE_WORKER else tr("İşe al: %s") % UiStyle.role_name(role)

## Başının üstündeki sarı işaretin de üstü.
func top_y() -> float:
	return minf(super.top_y(), -46.0)

func _on_interact(_actor: Node) -> void:
	var m := _manager()
	if m == null:
		return
	if can_send_to_camp():
		m.send_found_to_camp(self)
		return
	if not has_room():
		deny()
		return
	if not recruit_cost.is_empty() and not ResourceManager.spend(typed_cost(recruit_cost)):
		deny()
		return
	m.rescue(self)

## Kurtarılmış/kurtarılmamış görünümü (kayıt yüklemesi de bunu kullanır).
func set_rescued(value: bool) -> void:
	rescued = value
	visible = not value
	set_deferred("monitorable", not value and not sheltered)

## Çadıra girer ya da çıkar; görünürlüğü ve yürümeyi kamp yönetir.
func set_sheltered(value: bool) -> void:
	sheltered = value
	set_deferred("monitorable", not value and not rescued)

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

class_name QuestObjective
extends Resource
## Bir görevin tek hedefi (GDD 11.3). Görevin hedefleri sırayla etkinleşir; QuestManager etkin hedefi
## EventBus olayları ve sistem durumuyla izler. Hangi alanın kullanıldığı türe göre değişir:
##
## | type | target | amount | diğer |
## |---|---|---|---|
## | collect | kaynak türü (Const.RES_*) | depodaki miktar | |
## | rescue | survivor_id (boşsa herhangi biri) | kurtarma sayısı (target boşsa) | |
## | build | BuildingData.id | bina sayısı | |
## | reach_region | bölge id'si | | |
## | unlock_region | bölge id'si | | |
## | find_document | DocumentData.id | | |
## | survive_nights | boş: hedef etkinleştikten sonraki, "total": oyun başından beri geçen geceler | gece sayısı | |
## | role | birlik rolü (Const.ROLE_*) | o roldeki birlik sayısı | |
## | flag | StoryState bayrağı | | |
## | kill | ZombieStats.id (boşsa her tür) | adet | |
## | research | araştırma id'si | | |
## | upgrade | BuildingData.id | | level |
## | dialogue_choice | DialogueData.id | | choice, choice_key, choice_values |

const COLLECT := &"collect"
const RESCUE := &"rescue"
const BUILD := &"build"
const REACH_REGION := &"reach_region"
const UNLOCK_REGION := &"unlock_region"
const FIND_DOCUMENT := &"find_document"
const SURVIVE_NIGHTS := &"survive_nights"
const FLAG := &"flag"
const KILL := &"kill"
const RESEARCH := &"research"
const UPGRADE := &"upgrade"
const DIALOGUE_CHOICE := &"dialogue_choice"
const ROLE := &"role"
## survive_nights: hedef etkin olmadan geçen geceler de sayılır.
const TOTAL := "total"
const ALL_TYPES: Array[StringName] = [COLLECT, RESCUE, BUILD, REACH_REGION, UNLOCK_REGION, FIND_DOCUMENT,
	SURVIVE_NIGHTS, FLAG, KILL, RESEARCH, UPGRADE, DIALOGUE_CHOICE, ROLE]

@export_enum("collect", "rescue", "build", "reach_region", "unlock_region", "find_document",
	"survive_nights", "flag", "kill", "research", "upgrade", "dialogue_choice", "role") var type: String = "flag"
## Görev ekranında gösterilen kısa metin (ör. "Duvar kur").
@export var description := ""
## Doluysa gündüz `description` yerine bu gösterilir (gece hedefinde: gündüz yapılacak hazırlık).
@export var day_description := ""
@export var target := ""
@export var amount := 1
## upgrade: istenen bina seviyesi.
@export var level := 2
## dialogue_choice: isteğe bağlı diyalog; hedef etkinleşince (ve kayıt yüklenince) istenir.
## Verilirse `target` boş bırakılabilir (diyaloğun id'si kullanılır). Diğer türlerde de hedefi açıklamak için verilebilir.
@export var dialogue: DialogueData
## dialogue_choice: beklenen seçenek sırası (-1: herhangi bir seçenek).
@export var choice := -1
## dialogue_choice: seçim bu anahtarla StoryState.set_choice'a yazılır (boşsa yazılmaz), ör. "choice_1".
@export var choice_key := ""
## dialogue_choice: seçenek sırası → kaydedilecek değer, ör. ["help", "force"]. Eksikse sıra numarası yazılır.
@export var choice_values: PackedStringArray = PackedStringArray()

static func make(p_type: StringName, p_target: String = "", p_amount: int = 1, p_description: String = "") -> QuestObjective:
	var o := QuestObjective.new()
	o.type = String(p_type)
	o.target = p_target
	o.amount = p_amount
	o.description = p_description
	return o

## Şu an gösterilecek metin (çevrilmemiş).
func current_description() -> String:
	return day_description if day_description != "" and not DayNightManager.is_night() else description

## Hedefin ulaşılması gereken değeri (ilerleme çubuğu için).
func goal() -> int:
	match StringName(type):
		COLLECT, BUILD, SURVIVE_NIGHTS, KILL, ROLE:
			return maxi(amount, 1)
		RESCUE:
			return 1 if target != "" else maxi(amount, 1)
		UPGRADE:
			return maxi(level, 1)
	return 1

## dialogue_choice: beklenen diyaloğun id'si (target, boşsa dialogue.id).
func dialogue_id() -> StringName:
	if target != "":
		return StringName(target)
	return dialogue.id if dialogue else &""

## dialogue_choice: seçenek sırasının StoryState'e yazılacak değeri.
func choice_value(index: int) -> StringName:
	if index >= 0 and index < choice_values.size():
		return StringName(choice_values[index])
	return StringName(str(index))

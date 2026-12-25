class_name QuestData
extends Resource
## Görev verisi (GDD 11, 15.4). Dosyalar: data/quests/*.tres. QuestManager klasördeki her dosyayı yükler.
## Ön şartlar sağlanınca `auto_start` görevler kendiliğinden başlar. Ana görevler ayrıca
## `StoryState.chapter >= chapter` ister. Hedefler sırayla tamamlanır; sonuncusu bitince ödüller verilir.

@export var id: StringName = &""
@export var title := ""
@export_multiline var description := ""
## Ana hikâye görevi mi (false: yan görev).
@export var is_main := false
## Ana görevin ait olduğu hikâye bölümü (docs/HIKAYE.md, 1-10). 0: bölüm şartı yok.
@export var chapter := 0

@export_group("Başlama")
## Bu bayrakların hepsi konmuş olmalı.
@export var prerequisite_flags: PackedStringArray = PackedStringArray()
## Bu görevlerin hepsi tamamlanmış olmalı.
@export var prerequisite_quests: PackedStringArray = PackedStringArray()
## Şartlar sağlanınca kendiliğinden başlar (false: yalnızca start() ya da başka görevin ödülüyle).
@export var auto_start := false

@export_group("Hedefler")
@export var objectives: Array[QuestObjective] = []
## Bu görev sürerken doktorun harcamayacağı miktarlar (tür → miktar): sonraki bölümün istediği malzeme erimesin.
@export var keep_goods: Dictionary = {}

@export_group("Ödüller")
## Depoya eklenir, ör. {"wood": 20}. Kapasite doluysa fazlası kaybolur.
@export var reward_resources: Dictionary = {}
## Kaynak ödülü bu günden başlayarak verilir; görev daha erken biterse verilmez (0: her gün).
@export var reward_from_day := 0
## StoryState'e konacak bayraklar.
@export var reward_flags: PackedStringArray = PackedStringArray()
## 0'dan büyükse StoryState.set_chapter(set_chapter).
@export var set_chapter := 0
## Görev bitince başlatılacak görevler (ön şartları yine aranır).
@export var start_quests: PackedStringArray = PackedStringArray()

@export_group("Diyalog")
## Görev başlarken istenir (EventBus.dialogue_requested).
@export var start_dialogue: DialogueData
## Görev bitince istenir.
@export var complete_dialogue: DialogueData

@export_group("Başarısızlık")
## Görev etkinken bu bayrak konursa görev başarısız olur (boş: başarısız olamaz).
@export var fail_flag := ""

## Görev bugün biterse gelecek kaynak ödülü.
func current_reward() -> Dictionary:
	return reward_resources if DayNightManager.day >= reward_from_day else {}

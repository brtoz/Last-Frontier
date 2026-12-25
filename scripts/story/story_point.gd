class_name StoryPoint
extends Interactable
## Hikâye etkileşim noktası (Q). Bölge sahnelerinde `StoryMarkers/StorySpotN` altına konur.
## Görev verisinin anlatamadığı "bir yerde bir şey yap" adımları için: Selim'le konuşmak, jeneratörü
## yakıtla çalıştırmak, Erdem'in telsizi, tedavi prototipi, yayın odası, gözetleme kulesi.
##
## - `required_flags` hepsi konmadan görünmez ve etkileşilemez.
## - Etkileşimde (varsa) `cost` harcanır, `document` arşive eklenir, `dialogue` istenir, `set_flag` konur.
## - Durumunu kendisi kaydetmez: `set_flag` konmuşsa yapılmış sayılır (bayrak StoryState ile kaydedilir).

## Yaralı lideri iyileştiren noktalar (`heal_radius` > 0): revir ve ilk yardım noktaları.
const GROUP_HEAL := &"heal_points"

## Etkileşim fiili (ör. "Konuş", "Çalıştır").
@export var verb := "İncele"  # i18n
## Nesnenin adı (ör. "Selim", "Jeneratör").
@export var title := ""
## Görünmek ve etkileşilebilmek için gereken bayraklar.
@export var required_flags: PackedStringArray = PackedStringArray()
## Etkileşimin bedeli, ör. {"fuel": 4}.
@export var cost: Dictionary = {}
## Bedel yerleşimden götürülür: yetmiyorsa görev satırı lideri buraya yollamaz, eksiği toplatır (`QuestTarget.missing_goods`).
@export var bring_from_home := false
## Etkileşimde liderin canı dolar: uzak yolun sonundaki barınakta yarası sarılır, dönüş yolunu sağ geçebilsin.
@export var heals_leader := false
## Revir: dokunmadan, bu kadar (px) yakınından geçen yaralı liderin canı dolar; bitmez, istemi yoktur (0: kapalı).
@export var heal_radius := 0.0
## İlk yardım noktası: can geçerken değil, çatışma yokken dibinde durunca, Karargâh'ın yanındaki hızla dolar.
@export var heals_slowly := false
## Etkileşimde konan bayrak (yapıldı bilgisi de budur).
@export var set_flag := ""
## Etkileşimde istenen diyalog.
@export var dialogue: DialogueData
## Etkileşimde belge arşivine eklenen belge.
@export var document: DocumentData
## Yapıldıktan sonra gizlensin mi.
@export var hide_when_done := true

func _ready() -> void:
	super._ready()
	EventBus.story_flag_set.connect(func(_f: StringName) -> void: _sync())
	EventBus.load_completed.connect(func(_ok: bool) -> void: _sync())
	_sync.call_deferred()
	set_physics_process(heal_radius > 0.0)
	if heal_radius > 0.0:
		add_to_group(GROUP_HEAL)

func _physics_process(delta: float) -> void:
	var leader := get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Player
	if leader != null and is_available() and absf(leader.global_position.x - global_position.x) <= heal_radius:
		if not heals_slowly:
			_heal(leader)
		elif not leader.is_dead and leader.gun.is_resting():
			leader.health.heal(leader.gun.config.heal_per_sec * delta)

func _heal(leader: Player) -> void:
	if leader.is_dead or leader.health.health >= leader.health.max_health:
		return
	leader.health.heal(leader.health.max_health)
	AudioManager.play_sfx(&"sfx_unit_healed", global_position)

func is_done() -> bool:
	return set_flag != "" and StoryState.has_flag(StringName(set_flag))

func is_available() -> bool:
	return StoryState.has_all(Array(required_flags))

func get_prompt() -> String:
	var text := get_title()
	if cost.is_empty():
		return text
	text += " (%s)" % BuildingData.format_cost(typed_cost(cost))
	if not can_afford():
		text += " - " + tr("yetersiz")
	return text

func pay_cost(_actor: Node) -> Dictionary:
	return typed_cost(cost) if is_available() and not is_done() else {}

func get_title() -> String:
	return tr(verb) if title == "" else "%s: %s" % [tr(verb), tr(title)]

## Bedel yetmese de hedeflenebilir (istem "yetersiz" gösterir); etkileşim bedel ödenemezse bir şey yapmaz.
func can_interact(_actor: Node) -> bool:
	return is_available() and not is_done() and heal_radius <= 0.0

func can_afford() -> bool:
	return ResourceManager.can_afford(typed_cost(cost))

func _on_interact(actor: Node) -> void:
	if not typed_cost(cost).is_empty() and not ResourceManager.spend(typed_cost(cost)):
		return
	var leader := actor as Player
	if heals_leader and leader != null:
		_heal(leader)
	if document:
		var qm := QuestManager.find(get_tree())
		if qm:
			qm.add_document(document)
	if dialogue:
		EventBus.dialogue_requested.emit(dialogue)
	if set_flag != "":
		StoryState.set_flag(StringName(set_flag))
	_sync()

func _sync() -> void:
	if not is_inside_tree():
		return
	if document:
		var qm := QuestManager.find(get_tree())
		if qm:
			qm.register_document(document)
	var shown := is_available() and not (hide_when_done and is_done())
	visible = shown
	set_deferred("monitorable", shown and not is_done())

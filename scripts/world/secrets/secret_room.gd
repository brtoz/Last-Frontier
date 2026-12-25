class_name SecretRoom
extends Interactable
## Gizli oda (A4, GDD 3.4, KARARLAR 60). Başlangıç dışındaki her bölgede bir tane; bölge sahnesinde
## `Secrets` kapsayıcısının altında durur. Görünüşü çatlak duvar / kilitli bodrum kapağı / çökmüş
## tünel ağzıdır; açıkça işaretlenmez, yalnızca çatlaktan sızan loş ışık titrer.
##
## Açma (etkileşim): şartlar sağlanmazsa istem eksiği söyler, hiçbir şey olmaz.
## - `requires_engineer`: yerleşimde en az bir mühendis olmalı (UnitManager.get_counts()).
## - `required_equipment`: bu ekipman bulunmuş olmalı (Equipment.has), ör. Alet Çantası.
## - `day_only`: gece açılamaz (karanlık; DayNightManager.is_night()).
## İçerik (bir kez): nadir ekipman (`Equipment.grant`), kaynaklar (doğrudan stoğa, çantayı atlar) ve
## isteğe bağlı belge (QuestManager arşivi). Açılınca `EventBus.secret_found(region_id, secret_id)`.
## Kayıt: `saveable`, kimlik `secret:<bölge>_<kimlik>` (SaveManager LOAD_ORDER `secret:` öneki).
## Grup `secret_rooms` (arayüz/test için `SecretRoom.all(tree)`).

const GROUP := &"secret_rooms"

enum Look { CRACKED_WALL, HATCH, TUNNEL }

const FRAMES := {
	Look.CRACKED_WALL: "res://assets/environment/secrets/secret_wall/secret_wall_frames.tres",
	Look.HATCH: "res://assets/environment/secrets/secret_hatch/secret_hatch_frames.tres",
	Look.TUNNEL: "res://assets/environment/secrets/secret_tunnel/secret_tunnel_frames.tres",
}

## Açılmama nedenleri (`block_reason`).
const BLOCK_NONE := &""
const BLOCK_OPENED := &"opened"
const BLOCK_ENGINEER := &"engineer"
const BLOCK_RESEARCH := &"research"
const BLOCK_EQUIPMENT := &"equipment"
const BLOCK_NIGHT := &"night"

## Bölge içinde benzersiz kimlik (ör. "bodrum"). Boşsa düğüm adı.
@export var secret_id := ""
## Boşsa üstteki Region'un kimliği.
@export var region_id: StringName = &""
@export var look: Look = Look.CRACKED_WALL
## Görünen ad (Türkçe kaynak metin, tr() ile çizilir).
@export var display_name := "Çatlak duvar"  # i18n
## Açma fiili (istemde).
@export var action_verb := "Aç"  # i18n

@export_group("Şartlar")
@export var requires_engineer := false
@export var required_equipment: StringName = &""
## GDD 3.3: boş değilse bu araştırma tamamlanmadan açılamaz.
@export var required_research: StringName = &""
@export var day_only := false

@export_group("İçerik")
@export var reward_equipment: StringName = &""
## Doğrudan stoğa giren kaynaklar: {"metal": 6, "medicine": 2}
@export var reward_resources: Dictionary = {}
@export var document: DocumentData

var opened := false
## Son açılışta verilen kaynaklar (arayüz bildirimi için).
var last_loot: Dictionary = {}

var _visual: VisualComponent

func _ready() -> void:
	super._ready()
	add_to_group(Const.GROUP_SAVEABLE)
	add_to_group(GROUP)
	if prompt == "Etkileşim":
		prompt = action_verb
	_visual = VisualComponent.of(self)
	if _visual:
		var f := VisualKit.load_frames(String(FRAMES.get(look, "")))
		if f:
			VisualKit.apply_frames(_visual, f)
	_refresh()
	# Belge arşivi verisini tanısın (kayıttan gelen belge kimliği listede görünsün).
	_register_document.call_deferred()
	EventBus.load_completed.connect(func(_ok: bool) -> void: _register_document())

func _register_document() -> void:
	if document == null or not is_inside_tree():
		return
	var m := QuestManager.find(get_tree())
	if m != null:
		m.register_document(document)

static func all(tree: SceneTree) -> Array[SecretRoom]:
	var out: Array[SecretRoom] = []
	for n in tree.get_nodes_in_group(GROUP):
		if n is SecretRoom:
			out.append(n as SecretRoom)
	return out

func get_region_id() -> StringName:
	if region_id != &"":
		return region_id
	var n: Node = get_parent()
	while n != null:
		if n is Region:
			return (n as Region).id
		n = n.get_parent()
	return &""

func get_secret_id() -> StringName:
	return StringName(secret_id if secret_id != "" else String(name))

# --- Şartlar ---
func block_reason() -> StringName:
	if opened:
		return BLOCK_OPENED
	if day_only and DayNightManager.is_night():
		return BLOCK_NIGHT
	if required_equipment != &"" and not Equipment.has(required_equipment):
		return BLOCK_EQUIPMENT
	if required_research != &"" and is_inside_tree() and not ResearchManager.is_research_done(get_tree(), required_research):
		return BLOCK_RESEARCH
	if requires_engineer and not has_engineer():
		return BLOCK_ENGINEER
	return BLOCK_NONE

func can_open() -> bool:
	return block_reason() == BLOCK_NONE

## Yerleşimde mühendis var mı (UnitManager yoksa yok sayılır).
func has_engineer() -> bool:
	if not is_inside_tree():
		return false
	var um := get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER)
	if um == null or not um.has_method(&"get_counts"):
		return false
	var counts: Dictionary = um.call(&"get_counts")
	return int(counts.get(Const.ROLE_ENGINEER, 0)) > 0

# --- Etkileşim ---
func can_interact(_actor: Node) -> bool:
	# Şart eksikken de true: istem eksiği söyler (RegionObstacle gibi).
	return not opened

func get_prompt() -> String:
	var n := tr(display_name)
	match block_reason():
		BLOCK_OPENED:
			return n
		BLOCK_NIGHT:
			return tr("%s: karanlıkta açılamaz") % n
		BLOCK_EQUIPMENT:
			var d := Equipment.get_data(required_equipment)
			var eq := tr(d.display_name) if d != null else String(required_equipment)
			return tr("%s: %s gerekli") % [n, eq]
		BLOCK_RESEARCH:
			return tr("%s: %s araştırması gerekli") % [n, ResearchManager.title_of(get_tree(), required_research)]
		BLOCK_ENGINEER:
			return tr("%s: mühendis gerekli") % n
	return "%s: %s" % [tr(action_verb), n]

func locked_research() -> String:
	return ResearchManager.title_of(get_tree(), required_research) if block_reason() == BLOCK_RESEARCH else ""

func _on_interact(_actor: Node) -> void:
	try_open()

## Şartlar uygunsa odayı açar ve içeriği verir. Döner: açıldı mı.
func try_open() -> bool:
	if not can_open():
		return false
	opened = true
	last_loot = {}
	for type in reward_resources:
		var n := int(reward_resources[type])
		if n > 0:
			ResourceManager.add(StringName(type), n)
			last_loot[StringName(type)] = n
	if reward_equipment != &"":
		Equipment.grant(reward_equipment)
	if document != null and is_inside_tree():
		var m := QuestManager.find(get_tree())
		if m != null:
			m.register_document(document)
			m.add_document(document)
	_refresh()
	EventBus.secret_found.emit(get_region_id(), get_secret_id())
	return true

func _refresh() -> void:
	set_deferred("monitorable", not opened)
	var closed := get_node_or_null("Visual/Closed") as CanvasItem
	var open := get_node_or_null("Visual/Open") as CanvasItem
	if closed:
		closed.visible = not opened
	if open:
		open.visible = opened
	if _visual and _visual.has_frames():
		_visual.play(&"open" if opened else &"idle")

# --- Kayıt sözleşmesi ---
func get_save_id() -> String:
	return "secret:%s_%s" % [get_region_id(), get_secret_id()]

func get_save_data() -> Dictionary:
	return {"opened": opened}

func load_save_data(data: Dictionary) -> void:
	opened = bool(data.get("opened", false))
	_refresh()

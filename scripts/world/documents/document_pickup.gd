class_name DocumentPickup
extends Interactable
## Toplanabilir hikâye belgesi (GDD 11.4). Oyuncu "Oku" ile etkileşince belge QuestManager arşivine
## eklenir ve EventBus.document_found yayılır; belge okuyucuyu R açar. Bulunan belge gizlenir.
## Durumunu kendisi kaydetmez: arşivden okur (QuestManager.has_document), kayıt yüklenince yeniler.
## Bölgelere yerleştirmeyi P ve Q yapar: bölgenin `Pickups` kapsayıcısına örnek ekleyip `document` verin.

@export var document: DocumentData

var found := false

func _ready() -> void:
	super._ready()
	if prompt == "Etkileşim":
		prompt = "Oku"  # i18n
	EventBus.document_found.connect(_on_document_found)
	EventBus.load_completed.connect(func(_ok: bool) -> void: _sync())
	_sync.call_deferred()

func get_prompt() -> String:
	if document and document.title != "":
		return "%s: %s" % [tr(prompt), tr(document.title)]
	return tr(prompt)

func can_interact(_actor: Node) -> bool:
	return not found and document != null and _manager() != null

func _on_interact(_actor: Node) -> void:
	var m := _manager()
	if m == null or document == null:
		return
	m.add_document(document)
	_set_found(true)

func _on_document_found(document_id: StringName) -> void:
	if document and document.id == document_id:
		_set_found(true)

## Arşivle eşitle (arşive belge verisini de tanıtır).
func _sync() -> void:
	var m := _manager()
	if m == null or document == null:
		return
	m.register_document(document)
	_set_found(m.has_document(document.id))

func _set_found(value: bool) -> void:
	found = value
	visible = not value
	set_deferred("monitorable", not value)

func _manager() -> QuestManager:
	if not is_inside_tree():
		return null
	return QuestManager.find(get_tree())

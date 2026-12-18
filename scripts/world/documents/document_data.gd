class_name DocumentData
extends Resource
## Hikâye belgesi (GDD 11.4: notlar, emirler, laboratuvar kayıtları). Bulununca belge arşivine
## eklenir (QuestManager.documents()) ve Görev ekranında okunur. Dosyalar: data/quests/documents/*.tres

@export var id: StringName = &""
@export var title := ""
@export_multiline var text := ""
## Bulunduğu bölgenin id'si (bilgi amaçlı; arşivde gruplama için).
@export var region: StringName = &""

static func make(p_id: StringName, p_title: String, p_text: String = "", p_region: StringName = &"") -> DocumentData:
	var d := DocumentData.new()
	d.id = p_id
	d.title = p_title
	d.text = p_text
	d.region = p_region
	return d

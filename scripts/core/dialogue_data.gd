class_name DialogueData
extends Resource
## Diyalog verisi (Aşama 6). Biri `EventBus.dialogue_requested.emit(dialogue)` yayar; diyalog kutusu
## (R) satırları gösterir, bitince `EventBus.dialogue_finished.emit(id, choice_index)` yayar
## (seçenek yoksa -1). Arayüz yokken diyalog yalnızca beklemede kalır; oyunu durdurmaz.

@export var id: StringName = &""
## Her satır: {"speaker": "Ece", "text": "..."}. Konuşmacı boşsa anlatıcı metni.
@export var lines: Array[Dictionary] = []
## Son satırdan sonra gösterilen seçenek metinleri (boşsa seçim yok).
@export var choices: PackedStringArray = PackedStringArray()
## Açıkken oyun duraklatılsın mı (karar diyalogları için).
@export var pauses_game := false

static func make(dialogue_id: StringName, speaker_text_pairs: Array, choice_texts: PackedStringArray = PackedStringArray()) -> DialogueData:
	var d := DialogueData.new()
	d.id = dialogue_id
	for pair in speaker_text_pairs:
		d.lines.append({"speaker": String(pair[0]), "text": String(pair[1])})
	d.choices = choice_texts
	return d

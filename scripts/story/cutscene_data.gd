class_name CutsceneData
extends Resource
## Bir ara sahne (B2, KARARLAR 62): 3–5 pano, tetik ve müzik. Veri: `data/story/cutscenes/<id>.tres`.
## Tetiklerden biri doldurulur (CutsceneDirector okur):
## - `trigger_chapter`: hikâye bu bölüme girince (yeni oyunda 0 → 1; kayıt yüklenirken değil).
## - `trigger_flag`: StoryState bu bayrağı ilk kez koyunca.
## - `trigger_ending`: `EventBus.story_ending_reached` bu finalle gelince (sonsöz ekranından önce).

@export var id: StringName = &""
## Tekrar izleme listesindeki ad.
@export var title := ""
@export var panels: Array[CutscenePanel] = []
@export var trigger_chapter := 0
@export var trigger_flag: StringName = &""
@export var trigger_ending: StringName = &""
## Oynarken çalan müzik durumu (AudioManager: story, final ...). Boşsa müzik değişmez.
@export var music: StringName = &"story"
## Bitince önceki müzik geri gelsin mi (finallerde sonsöz ekranı final müziğiyle sürer).
@export var restore_music := true

## Kalıcı "bu kayıtta gösterildi" bayrağı (StoryState, kayda girer).
func seen_flag() -> StringName:
	return StringName("ara_sahne_" + String(id))

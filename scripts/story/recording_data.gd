class_name RecordingData
extends Resource
## Ses kaydı (B2): teyp ya da telsiz kaydı. Veri: `data/story/recordings/<id>.tres`.
## Oyunda altyazıyla çalınır; ses dosyası yoksa yalnız altyazı okuma süresince gösterilir.
## Seslendirme dışarıda üretilir (ElevenLabs, koordinatör): dosya adları sabittir,
## `assets/story/recordings/<id>_tr.ogg` ve `<id>_en.ogg`. Tarifler: docs/bolumler/B2-SESLER.md.

const AUDIO_DIR := "res://assets/story/recordings"

@export var id: StringName = &""
## Arşivdeki ad (ör. "Muhtarın teybi").
@export var title := ""
## &"tape" (teyp) ya da &"radio" (telsiz).
@export var kind: StringName = &"tape"
## Ana konuşan (karakter kimliği ya da kısa ad; ses tarifi için). Görünen adlar satırlarda.
@export var speaker := ""
## Altyazı satırları: [{speaker, text}] (Türkçe; ekrana `tr()` ile basılır). Bir satır = bir altyazı.
@export var lines: Array[Dictionary] = []
## Ses tarifi (ElevenLabs için; ekranda görünmez): yaş, ton, ortam.
@export_multiline var voice := ""
## Seslendirmenin hedef süresi (sn); ses dosyası yokken altyazı en az bu kadar kalır.
@export var target_seconds := 20.0
## Bulunduğu bölge (haritadaki teyp) ya da boş (bir anla gelir).
@export var region: StringName = &""
## Boş değilse: StoryState bu bayrağı koyunca kayıt bulunur ve çalar (telsiz/belge anları).
@export var found_on_flag: StringName = &""

## Kalıcı "bulundu" bayrağı (StoryState, kayda girer).
func found_flag() -> StringName:
	return StringName("kayit_" + String(id))

## Dil için ses dosyası yolu ("tr" ya da "en").
func audio_path(lang: String) -> String:
	return AUDIO_DIR.path_join("%s_%s.ogg" % [id, "en" if lang == "en" else "tr"])

## Etkin dilin ses dosyası; yoksa null (altyazı kipinde çalınır).
func audio_stream(lang: String) -> AudioStream:
	var p := audio_path(lang)
	if ResourceLoader.exists(p):
		return load(p) as AudioStream
	return null

## Altyazının bütün metni (çevrilmiş), okuma süresi hesabı için.
func subtitle_chars() -> int:
	var n := 0
	for l in lines:
		n += TranslationServer.translate(String(l.get("text", ""))).length()
	return n

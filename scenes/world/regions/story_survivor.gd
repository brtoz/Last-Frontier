class_name StorySurvivor
extends Survivor
## Hikâye karakteri olan hayatta kalan (Aşama 6, P): `survivor_id` sabittir (kemal, leyla, selim, erdem).
## `interact_enabled = false` iken oyuncu etkileşemez (kurtarılamaz): Q bu karakterleri diyaloğa bağlar
## (ör. Selim kurtarılmaz, Erdem bir telsiz noktasıdır). Q, karakteri hikâyede açınca `interact_enabled`
## değerini değiştirir ya da kendi etkileşimini ekler.

## Kapalıyken etkileşim yok (yer tutucu karakter).
@export var interact_enabled := true

func can_interact(actor: Node) -> bool:
	return interact_enabled and super.can_interact(actor)

## A2 (KARARLAR 63): hikâye karakterleri nüfus sınırını aşar; hikâye kilitlenmez.
func is_story_character() -> bool:
	return true

class_name Interactable
extends Area2D
## Oyuncunun etkileşim butonuyla kullanabildiği nesnelerin temel sınıfı.
## Alt sınıflar _on_interact() ve gerekirse can_interact() fonksiyonlarını yazar.

signal interacted(actor: Node)

## `prompt_icon`: asma kilit.
const LOCK := &"lock"

## Etkileşim butonunda gösterilecek kısa metin (ör. "Topla", "İnşa et: 5 odun").
@export var prompt := "Etkileşim"

func _ready() -> void:
	add_to_group(Const.GROUP_INTERACTABLES)
	collision_layer = Const.layer_bit(Const.LAYER_INTERACTABLES)
	collision_mask = 0
	monitoring = false
	monitorable = true

func can_interact(_actor: Node) -> bool:
	return true

func get_prompt() -> String:
	return prompt

## Etkileşimin bedeli ({StringName: int}). Boş değilse oyuncu basılı tutarak öder (`HoldPayment`) ve nesnenin
## üstünde bedel yuvaları görünür. Bedelsizken ya da başka bir engel varken (kilit, yer yok) boş döner:
## o zaman kısa dokunuş yeter ve engeli `get_prompt()` söyler. Kaynak yetmese de bedel döner.
func pay_cost(_actor: Node) -> Dictionary:
	return {}

## Bedel yuvalarının üstünde yazan kısa ad (bedel yazılmaz; yuvalar gösterir).
func get_title() -> String:
	return get_prompt()

## Dünyada nesnenin üstünde yazan kısa ad (`paying`: oyuncu basılı tutuyor). Tam metin `get_title`'dadır.
func get_short_title(_paying := false) -> String:
	return get_title()

## Bedelsiz nesnenin üstünde duran kısa istem. Tam cümle (`get_prompt`) reddedilen dokunuşun bildiriminde çıkar.
func get_short_prompt() -> String:
	return get_prompt()

## Kısa istemin önündeki simge: kaynak türü ya da `LOCK`; yoksa boş.
func prompt_icon() -> StringName:
	return &""

## Nesnenin kilidini açacak araştırmanın adı (yoksa boş): dünyada cümle yerine kilit simgesiyle yazılır.
func locked_research() -> String:
	return ""

## Nesne çiziminin tepesi (yerel y, yukarısı negatif); ad ve bedel yuvaları bunun üstünde durur.
func top_y() -> float:
	return VisualKit.top_y(self)

## Oyuncu çağırır. Alt sınıflar bunu değil _on_interact'i değiştirir.
func interact(actor: Node) -> void:
	if not can_interact(actor):
		return
	_on_interact(actor)
	interacted.emit(actor)

## Etkileşim reddedildi (ör. kaynak yetmiyor): ret sesi çalar ve nedeni (istem metni) kısa bildirim olarak çıkar.
func deny() -> void:
	EventBus.interaction_denied.emit(self, get_prompt())

## Sahnede String anahtarla yazılabilen bedeli StringName anahtarlı kopyaya çevirir.
static func typed_cost(c: Dictionary) -> Dictionary:
	var out := {}
	for type in c:
		out[StringName(type)] = int(c[type])
	return out

func _on_interact(_actor: Node) -> void:
	pass

class_name Interactable
extends Area2D
## Oyuncunun etkileşim butonuyla kullanabildiği nesnelerin temel sınıfı.
## Alt sınıflar _on_interact() ve gerekirse can_interact() fonksiyonlarını yazar.

signal interacted(actor: Node)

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

## Oyuncu çağırır. Alt sınıflar bunu değil _on_interact'i değiştirir.
func interact(actor: Node) -> void:
	if not can_interact(actor):
		return
	_on_interact(actor)
	interacted.emit(actor)

## Etkileşim reddedildi (ör. kaynak yetmiyor): ret sesi çalar ve nedeni (istem metni) kısa bildirim olarak çıkar.
func deny() -> void:
	EventBus.interaction_denied.emit(self, get_prompt())

func _on_interact(_actor: Node) -> void:
	pass

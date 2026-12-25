class_name RoleStand
extends Interactable
## Rol tezgâhı (Kingdom tarzı alet/silah askısı): oyuncu basılı tutup bedelini ödeyince (bedelsizse dokununca) `from_role` rolündeki
## bir birlik tezgâha yürür ve varınca `to_role` rolüne geçer (silahı ya da aleti alır). Binanın sahnesinde alt düğümdür;
## bina yıkılınca onunla birlikte gider. Roller artık yönetim menüsünden değil buradan verilir.
## Kurallar UnitManager'dadır (`role_change_block`): ilk asker Karargâh'taki silah askısından çıkar, sonrakiler
## için Kışla; işçi → mühendis için Mühendislik Atölyesi kurulu olmalıdır. Son işçi hiçbir tezgâha çağrılmaz.

## Sahnelerde verilen adlar ve eylemler (çeviri çıkarma betiği buradan okur).
const NAME_TOOL_BENCH := "Alet tezgâhı"  # i18n
const NAME_APRON_RACK := "İş önlüğü askısı"  # i18n
const VERB_GIVE_TOOLS := "Alet ver"  # i18n
const VERB_DISARM := "Silahı bıraktır"  # i18n

@export var from_role: StringName = Const.ROLE_WORKER
@export var to_role: StringName = Const.ROLE_SOLDIER
## Görünen ad, ör. "Silah askısı".
@export var display_name := "Silah askısı"  # i18n
## Eylem, ör. "Silah ver".
@export var action_verb := "Silah ver"  # i18n
## Bedel, ör. {"ammo": 5, "metal": 2}. Boşsa bedelsiz.
@export var cost: Dictionary = {}
## Tezgâh çizimi (Pixelbolt). Dosya yoksa yer tutucu çokgenler görünür.
@export var texture_path := "res://assets/environment/stand_weapon/stand_weapon.png"

func _ready() -> void:
	super._ready()
	var sprite := get_node_or_null("Sprite") as Sprite2D
	var placeholder := get_node_or_null("Placeholder") as Node2D
	var tex: Texture2D = load(texture_path) as Texture2D if texture_path != "" and ResourceLoader.exists(texture_path) else null
	if sprite != null:
		sprite.texture = tex
	if placeholder != null:
		placeholder.visible = tex == null

func can_interact(_actor: Node) -> bool:
	return true

func _manager() -> Node:
	return get_tree().get_first_node_in_group(Const.GROUP_UNIT_MANAGER) if is_inside_tree() else null

## Dönüştürülebilecek bir birlik var mı (kurallar UnitManager'da).
func has_candidate() -> bool:
	var um := _manager()
	return um != null and um.has_method(&"can_change_role") and bool(um.call(&"can_change_role", from_role, to_role))

## Dönüşümü engelleyen neden (`UnitManager.role_change_block`; engel yoksa boş).
func block_reason() -> StringName:
	var um := _manager()
	if um != null and um.has_method(&"role_change_block"):
		return um.call(&"role_change_block", from_role, to_role)
	return &"" if has_candidate() else &"no_unit"

## Şimdi ödenecek bedel. Silah askısında `weapon_cost` çarpanı (kilometre taşı bonusu, KARARLAR 115) uygulanır;
## her kaynak en az 1 kalır.
func current_cost() -> Dictionary:
	var mult := TechManager.modifier(&"weapon_cost") if to_role == Const.ROLE_SOLDIER else 1.0
	if is_equal_approx(mult, 1.0):
		return cost
	var out := {}
	for type in cost:
		out[type] = maxi(roundi(int(cost[type]) * mult), 1)
	return out

func missing_resources() -> Dictionary:
	var out := {}
	var now := current_cost()
	for type in now:
		var lack := int(now[type]) - ResourceManager.get_amount(StringName(type))
		if lack > 0:
			out[type] = lack
	return out

func get_prompt() -> String:
	var n := tr(display_name)
	match block_reason():
		&"":
			pass
		&"last_worker":
			return tr("Son işçi: önce birini işe al")
		&"barracks":
			return tr("Yeni asker için Kışla gerekli")
		_:
			return tr("%s: uygun %s yok") % [n, UiStyle.role_name(from_role).to_lower()]
	var missing := missing_resources()
	if not missing.is_empty():
		return tr("%s: %s eksik") % [n, BuildingData.format_cost(missing)]
	if cost.is_empty():
		return get_title()
	return "%s (%s)" % [get_title(), BuildingData.format_cost(current_cost())]

func pay_cost(_actor: Node) -> Dictionary:
	return typed_cost(current_cost()) if block_reason() == &"" else {}

## Bedelinde mermi varsa eldeki mermi de yazar: mermi göstergesi HUD'da ilk günlerde yoktur (`HudUnlocks`).
func get_title() -> String:
	var title := "%s: %s → %s" % [tr(action_verb), UiStyle.role_name(from_role), UiStyle.role_name(to_role)]
	if typed_cost(cost).has(Const.RES_AMMO):
		title = tr("%s (elde %d mermi)") % [title, ResourceManager.get_amount(Const.RES_AMMO)]
	return title

## Dünyada yalnız rol değişimi; eldeki mermi HUD'da belirir (yanındaki işin istediği kaynak).
func get_short_title(_paying := false) -> String:
	return "%s → %s" % [UiStyle.role_name(from_role), UiStyle.role_name(to_role)]

func _on_interact(_actor: Node) -> void:
	if not has_candidate():
		deny()
		return
	var typed := typed_cost(current_cost())
	if not typed.is_empty() and not ResourceManager.spend(typed):
		deny()
		return
	var um := _manager()
	if um.has_method(&"send_to_stand"):
		um.call(&"send_to_stand", from_role, to_role, global_position.x)
	else:
		um.call(&"change_role", from_role, to_role)

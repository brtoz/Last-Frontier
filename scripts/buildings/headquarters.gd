class_name Headquarters
extends Building
## Karargâh (Aşama 9, A2, GDD 8.2, KARARLAR 63). Yeni oyunda seviye 1 olarak kurulu gelir (inşa noktası
## `BuildSite.prebuilt_level`); seviye 2 ve 3 kaynakla yükseltilir. Seviyesi nüfus sınırını belirler:
## `Settlement.set_hq_level(level)` (10 / 16 / 24, veri `data/settlement/settlement.tres`).
## Kurulunca, seviye değişince, yüklemede ve yıkılınca (0: Karargâh yok) bildirir.
## Tezgâhlar (sahnede): sağda iş önlüğü (`RoleStand`), solda ilk askerin silah askısı (`WeaponStand`).
## Gece köylüler içine sığınır (`Unit.State.SHELTERED`).
## Üssün kalbidir (KARARLAR 82): duvarı aşan zombi buraya yürüyüp vurur (çarpışma katmanı 5), can çubuğu
## (`HealthBar`) hasar alınca görünür, yıkılınca oyun biter (GameState).

const GROUP := &"headquarters"

func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	Headquarters.sync_level(get_tree())

func _on_level_changed() -> void:
	Headquarters.sync_level(get_tree())

func _exit_tree() -> void:
	var t := get_tree()
	(func() -> void: Headquarters.sync_level(t)).call_deferred()

## Sahnedeki en yüksek Karargâh seviyesi (yoksa 0) `Settlement`'e bildirilir.
static func sync_level(tree: SceneTree) -> void:
	# Çıkışta ertelenmiş çağrı autoload'lar silindikten sonra gelebilir.
	if tree == null or tree.root == null:
		return
	var s := tree.root.get_node_or_null(^"Settlement")
	if s != null and is_instance_valid(s):
		s.set_hq_level(current_level(tree))

static func current_level(tree: SceneTree) -> int:
	var lv := 0
	if tree == null:
		return lv
	for b in tree.get_nodes_in_group(GROUP):
		if b is Headquarters and b.is_inside_tree() and not b.is_queued_for_deletion():
			lv = maxi(lv, (b as Headquarters).level)
	return lv

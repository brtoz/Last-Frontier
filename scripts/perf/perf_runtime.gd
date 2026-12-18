class_name PerfRuntime
extends Node
## Kalite seviyesini çalışma anında uygulayan düğüm (T). Autoload olarak (`Perf`) kaydedilmesi önerilir
## (çekirdek değişiklik isteği, T-performans-RAPOR.md); o zamana kadar herhangi bir sahneye eklenebilir.
##   - İlk açılışta (ayar dosyasında kalite yoksa) cihaz gücüne göre seviyeyi tahmin eder.
##   - Motor ayarlarını (`PerfQuality.apply_engine`) ve `perf_*` gruplarını uygular.
##   - `EventBus.settings_changed` gelince ve gruba yeni düğüm girince yeniden uygular.

## false: ilk açılış tahmini yapılmaz (test).
@export var estimate_on_first_run := true

var _applied_level := -1

func _ready() -> void:
	if estimate_on_first_run:
		PerfQuality.ensure_default()
	EventBus.settings_changed.connect(_on_settings_changed)
	get_tree().node_added.connect(_on_node_added)
	apply_now()

func apply_now() -> void:
	_applied_level = PerfQuality.level()
	PerfQuality.apply_engine(get_tree())
	PerfQuality.apply_groups(get_tree())

func _on_settings_changed() -> void:
	if PerfQuality.level() != _applied_level:
		apply_now()

## Gruba sonradan giren düğümler (sahne yüklenince, efekt doğunca): bir kare sonra uygula
## (gruba ekleme genelde düğümün kendi _ready'sinde olur).
func _on_node_added(n: Node) -> void:
	if n is Light2D or n is GPUParticles2D or n is CPUParticles2D or n is CanvasItem:
		_apply_one.call_deferred(n.get_instance_id())

func _apply_one(id: int) -> void:
	# Düğüm bir kare içinde silinmiş olabilir: nesne yerine kimlik taşınır (silinmiş nesne ertelenmiş çağrıda hata verir).
	var n := instance_from_id(id) as Node
	if n == null or not n.is_inside_tree():
		return
	if n.is_in_group(PerfQuality.GROUP_LIGHTS):
		PerfQuality.apply_light(n)
	elif n.is_in_group(PerfQuality.GROUP_PARTICLES):
		PerfQuality.apply_particles(n)
	elif n.is_in_group(PerfQuality.GROUP_PARALLAX):
		PerfQuality.apply_parallax_layer(n)

class_name PerfQuality
## Grafik kalite seviyeleri için ortak yardımcı (T, GDD 17.5 "cihaz performansına göre grafik ayarları").
## Seviye `Settings.quality`'dir (LOW, MEDIUM, HIGH); bu sınıf her seviyenin somut değerlerini verir ve
## ışık/parçacık/parallax düğümlerine uygular. Oyun mantığı (fizik, AI) kaliteden etkilenmez.
##
## Kullanım (S ve diğerleri):
##   - Doğrudan: `if PerfQuality.lights_enabled(): ...`, `p.amount = PerfQuality.particle_amount(32)`.
##   - Uygulayıcılar: `PerfQuality.apply_light(light)`, `PerfQuality.apply_particles(p, 32)`,
##     `PerfQuality.apply_parallax_layer(layer, index)`.
##   - Grupla (kod gerekmez): düğümü aşağıdaki gruplardan birine ekle; `PerfRuntime` açılışta, düğüm
##     ağaca girince ve ayar değişince uygular.
##       `perf_light`     Light2D (PointLight2D vb.): kapalı/açık, gölge.
##       `perf_particles` GPUParticles2D/CPUParticles2D: miktar ölçeklenir; temel miktar ilk görülen
##                        `amount`'tır (ya da `perf_base_amount` meta değeri).
##       `perf_parallax`  CanvasItem (Parallax2D/ParallaxLayer): `perf_layer_index` meta değeri
##                        (0 = en arka) seviye sınırının üstündeyse gizlenir.
## Değişince: `EventBus.settings_changed` (Settings yayar).

const GROUP_LIGHTS := &"perf_light"
const GROUP_PARTICLES := &"perf_particles"
const GROUP_PARALLAX := &"perf_parallax"
const META_BASE_AMOUNT := &"perf_base_amount"
const META_LAYER_INDEX := &"perf_layer_index"

## Seviye başına değerler: [LOW, MEDIUM, HIGH].
const PROFILES := {
	## 2D ışıklar (lamba, ateş). Düşükte kapalı (PLAN-ASAMA7, S).
	&"lights": [false, true, true],
	## Işık gölgeleri yalnız yüksekte.
	&"light_shadows": [false, false, true],
	## Parçacık miktar çarpanı ve tek yayıcının üst sınırı.
	&"particle_scale": [0.35, 0.65, 1.0],
	&"particle_max": [12, 32, 96],
	## Aynı anda görünen kısa ömürlü efekt (kan, toz, namlu) üst sınırı; havuz boyutu için de kullanılır.
	&"max_effects": [16, 32, 64],
	## Gösterilecek parallax katmanı sayısı (arkadan sayılır; ön katmanlar en son gider).
	&"parallax_layers": [2, 3, 4],
	## 2D ışık gölge dokusu boyutu (RenderingServer.canvas_set_shadow_texture_size).
	&"shadow_texture_size": [512, 1024, 2048],
	## true: görüntü 640x360 temel çözünürlükte çizilip büyütülür (Window.CONTENT_SCALE_MODE_VIEWPORT);
	## dolum (fill-rate) yükü ~10 kat azalır, yazılar da piksel görünür. false: canvas_items (keskin).
	&"low_res_render": [true, false, false],
	## Fizik adımı yetişemeyince kare başına en çok fizik adımı (fazlası oyunu yavaşlatır, takılmayı önler).
	&"max_physics_steps": [4, 6, 8],
}

## İlk açılış tahmini için eşikler (çekirdek sayısı, fiziksel bellek GB).
const LOW_MAX_CORES := 4
const LOW_MAX_RAM_GB := 3.0
const MEDIUM_MAX_CORES := 6
const MEDIUM_MAX_RAM_GB := 5.0

## Geçerli seviye (Settings.quality).
static func level() -> int:
	return int(Settings.quality)

## `key` değerinin `lvl` seviyesindeki karşılığı (lvl < 0: geçerli seviye).
static func value(key: StringName, lvl := -1) -> Variant:
	var row: Array = PROFILES[key]
	return row[clampi(level() if lvl < 0 else lvl, 0, row.size() - 1)]

static func lights_enabled(lvl := -1) -> bool:
	return bool(value(&"lights", lvl))

static func shadows_enabled(lvl := -1) -> bool:
	return bool(value(&"light_shadows", lvl))

static func parallax_layers(lvl := -1) -> int:
	return int(value(&"parallax_layers", lvl))

static func max_effects(lvl := -1) -> int:
	return int(value(&"max_effects", lvl))

static func low_res_render(lvl := -1) -> bool:
	return bool(value(&"low_res_render", lvl))

## Temel parçacık miktarının bu seviyedeki karşılığı (en az 1, üst sınırlı).
static func particle_amount(base_amount: int, lvl := -1) -> int:
	var scaled := int(round(float(base_amount) * float(value(&"particle_scale", lvl))))
	return clampi(scaled, 1, maxi(int(value(&"particle_max", lvl)), 1))

## Cihaz gücüne göre önerilen seviye: çekirdek sayısı ve fiziksel bellek.
## `cores`/`ram_gb` < 0 ise bu cihazdan okunur (test için elle verilebilir).
static func estimate_level(cores := -1, ram_gb := -1.0) -> int:
	if cores < 0:
		cores = OS.get_processor_count()
	if ram_gb < 0.0:
		var info := OS.get_memory_info()
		ram_gb = float(info.get("physical", -1)) / 1073741824.0
	# Bellek bilinmiyorsa (-1) yalnızca çekirdeğe bakılır.
	var ram_known := ram_gb > 0.0
	if cores <= LOW_MAX_CORES or (ram_known and ram_gb < LOW_MAX_RAM_GB):
		return Settings.Quality.LOW
	if cores <= MEDIUM_MAX_CORES or (ram_known and ram_gb < MEDIUM_MAX_RAM_GB):
		return Settings.Quality.MEDIUM
	return Settings.Quality.HIGH

## Ayar dosyasında kalite yoksa (ilk açılış) tahmini seviyeyi kurar. Döner: kurulduysa true.
static func ensure_default(path := Settings.PATH) -> bool:
	var cf := ConfigFile.new()
	if cf.load(path) == OK and cf.has_section_key("video", "quality"):
		return false
	Settings.set_quality(estimate_level())
	return true

# --- Uygulayıcılar ---
static func apply_light(light: Node, lvl := -1) -> void:
	if light is Light2D:
		var l := light as Light2D
		l.enabled = lights_enabled(lvl)
		l.shadow_enabled = l.enabled and shadows_enabled(lvl)

static func apply_particles(p: Node, base_amount := -1, lvl := -1) -> void:
	if not (p is GPUParticles2D or p is CPUParticles2D):
		return
	if base_amount < 0:
		if not p.has_meta(META_BASE_AMOUNT):
			p.set_meta(META_BASE_AMOUNT, int(p.get(&"amount")))
		base_amount = int(p.get_meta(META_BASE_AMOUNT))
	var n := particle_amount(base_amount, lvl)
	if int(p.get(&"amount")) != n:
		p.set(&"amount", n)

static func apply_parallax_layer(layer: Node, index := -1, lvl := -1) -> void:
	if not layer is CanvasItem:
		return
	if index < 0:
		index = int(layer.get_meta(META_LAYER_INDEX, 0))
	(layer as CanvasItem).visible = index < parallax_layers(lvl)

## Ağaçtaki tüm `perf_*` gruplarına geçerli seviyeyi uygular.
static func apply_groups(tree: SceneTree, lvl := -1) -> void:
	for n in tree.get_nodes_in_group(GROUP_LIGHTS):
		apply_light(n, lvl)
	for n in tree.get_nodes_in_group(GROUP_PARTICLES):
		apply_particles(n, -1, lvl)
	for n in tree.get_nodes_in_group(GROUP_PARALLAX):
		apply_parallax_layer(n, -1, lvl)

## Motor düzeyi ayarlar: çizim çözünürlüğü kipi, gölge dokusu, fizik adımı üst sınırı.
static func apply_engine(tree: SceneTree, lvl := -1) -> void:
	Engine.max_physics_steps_per_frame = int(value(&"max_physics_steps", lvl))
	RenderingServer.canvas_set_shadow_texture_size(int(value(&"shadow_texture_size", lvl)))
	if tree != null and tree.root != null:
		tree.root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT if low_res_render(lvl) \
				else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS

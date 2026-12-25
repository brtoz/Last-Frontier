class_name RimLight
## Karakterlerin gece kenar ışığı, ay yönünden: lider sıcak ve en parlak, birlik mavi, zombi soluk yeşil. Koyu ormanın
## önünde kim kimdir renginden anlaşılır. Tür başına tek ortak malzeme vardır; gücünü `DayNightVisual` verir, gündüz sıfırdır.

const SHADER: Shader = preload("res://shaders/rim_light.gdshader")
const ZOMBIE := &"zombie"
const LEADER := &"leader"
const UNIT := &"unit"
## Tür -> [gece ekranda görünecek renk, en büyük güç].
const KINDS := {
	LEADER: [Color("e09a55"), 0.85],
	UNIT: [Color("8babd2"), 0.72],
	ZOMBIE: [Color("a6c48f"), 0.75],
}

static var _materials := {}

static func shared(kind: StringName) -> ShaderMaterial:
	if not _materials.has(kind):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		_materials[kind] = m
	return _materials[kind]

## `d`: 0 gündüz .. 1 gece. `night`: dünyanın karartması; kenarın rengi ona bölünür ki ekranda istenen renk çıksın.
static func set_darkness(d: float, night: Color) -> void:
	for kind: StringName in KINDS:
		var c: Color = KINDS[kind][0]
		var m := shared(kind)
		m.set_shader_parameter("rim", Vector3(c.r / maxf(night.r, 0.2), c.g / maxf(night.g, 0.2), c.b / maxf(night.b, 0.2)))
		m.set_shader_parameter("power", smoothstep(0.45, 1.0, d) * float(KINDS[kind][1]))

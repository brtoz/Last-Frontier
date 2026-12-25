class_name AmbienceProp
extends Resource
## Oyun düzlemindeki süs: etkileşimi ve çarpışması yoktur, alt kenarı zemindedir (`RegionAmbience.props`).

@export var texture: Texture2D
## Bölge içindeki x'ler (orta nokta) ve aynalanmış çizilecekler.
@export var at: PackedFloat32Array = PackedFloat32Array()
@export var mirrored_at: PackedFloat32Array = PackedFloat32Array()

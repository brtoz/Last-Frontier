extends Polygon2D
## Ateş yer tutucusunun titremesi (Art Bible 5: ateş 4 kare @6). Kaliteden bağımsız, ucuz:
## yalnızca dikey ölçek tam sayı adımlarla değişir.

const FPS := 6.0
const SCALES: Array[float] = [1.0, 0.85, 1.1, 0.9]

var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	scale.y = SCALES[int(_t * FPS) % SCALES.size()]

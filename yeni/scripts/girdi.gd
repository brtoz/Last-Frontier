class_name Girdi
extends Node
## Dokunma ve tuş: ekranın yarısına basılı tut = yürü, aynı yana çift dokunup tut = koş, sağ alttaki düğme = öde.

signal duraklat

const ODE_YARICAP := 42.0
const DUR_YARICAP := 24.0
const CIFT := 0.35

var yon := 0
var kos := false
var ode := false
## Kapalıyken (menü, kapanış) hiçbir şey okunmaz.
var acik := false:
	set(v):
		acik = v
		var basili := _dokunus.keys()
		_dokunus.clear()
		_sira.clear()
		if not v:                                           # menü yalnız "ilk parmağı" dinler: yürüyen parmak basılı kalsa da öbürü düğmeye bassın
			for i: int in basili:
				var e := InputEventScreenTouch.new()
				e.index = i
				Input.parse_input_event(e)
		yon = 0
		kos = false
		ode = false
## Arayüz bildirir (görünüm pikseli).
var ode_yeri := Vector2(588, 310)
## Önünde ödenecek yer var mı; yoksa düğmenin yeri de sağa yürütür. Parmağın işi basıldığı an belirlenir, sonra değişmez.
var ode_acik := true
var dur_yeri := Vector2(616, 24)

var _dokunus := {}
var _sira: Array[int] = []
var _saat := 0.0
var _son_yan := 0
var _son_an := -9.0


func _physics_process(dt: float) -> void:
	_saat += dt
	if not acik:
		return
	var y := 0
	ode = Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_DOWN)
	for i in _sira:
		if _dokunus.has(i):
			if _dokunus[i] == 0:
				ode = true
			else:
				y = _dokunus[i]
	var tus := int(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) \
		- int(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	if tus != 0:
		y = tus
		kos = Input.is_physical_key_pressed(KEY_SHIFT)
	elif y == 0:
		kos = false
	yon = y


func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
		duraklat.emit()
		return
	if not acik:
		return
	if e is InputEventScreenTouch:
		var d := e as InputEventScreenTouch
		_sira.erase(d.index)
		if not d.pressed:
			_dokunus.erase(d.index)
			return
		if d.position.distance_to(dur_yeri) < DUR_YARICAP:
			duraklat.emit()
			return
		_sira.append(d.index)
		if ode_acik and d.position.distance_to(ode_yeri) < ODE_YARICAP:
			_dokunus[d.index] = 0
			return
		var yan := _yan(d.position)
		_dokunus[d.index] = yan
		if yan == _son_yan and _saat - _son_an < CIFT:
			kos = true
		_son_yan = yan
		_son_an = _saat
	elif e is InputEventScreenDrag:
		var s := e as InputEventScreenDrag
		if _dokunus.get(s.index, 0) != 0:
			_dokunus[s.index] = _yan(s.position)


func _yan(p: Vector2) -> int:
	return -1 if p.x < get_viewport().get_visible_rect().size.x * 0.5 else 1

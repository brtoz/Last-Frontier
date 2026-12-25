class_name CrowdSpread
## Duran askerler birkaç piksel arayla dizildiğinde sayıları seçilsin diye yalnız çizimlerine verilen kaydırma. Gerçek
## konum, menzil ve hedef seçimi değişmez. Her yanda en dıştaki asker yerinde kalır, arkasındakiler Karargâh'a doğru
## `GAP` arayla çizilir; sıra bir önde bir arkada iki derinliğe bölünür. Kayma `MAX_SHIFT`'i aşmaz: aynı noktada
## altıdan çok asker yığılınca sonrakiler yine üst üste biner (menzil için ilerleyen askerlerin hepsi duvarın iç
## kenarında aynı noktada durur; sınır üç askerlikken bir yanın altı askeri tek asker gibi görünüyordu). `CharacterAnimator` uygular.

const GAP := 13.0
## Çizim gerçek yerinden en çok bu kadar kayar (px).
const MAX_SHIFT := 66.0
## Öndeki sıranın aşağı kayması (px).
const DEPTH := 4.0
## Kaymaya geçiş hızı (px/sn).
const SPEED := 40.0
## Asker olmayanlar: sayılır yakınlık, aradaki açıklık, en büyük kayma ve öndekinin aşağı kayması (px).
const OTHERS_NEAR := 11.0
const OTHERS_GAP := 13.0
const OTHERS_MAX := 20.0
const OTHERS_DEPTH := 2.0
const REFRESH_MSEC := 200
## Bu hızın üstündeki asker yürüyordur, dizilmez.
const STAND_SPEED := 2.0

static var _offsets := {}
static var _next_msec := 0

## Birliğin çizim kayması; duran asker değilse sıfır.
static func offset_of(unit: Node2D) -> Vector2:
	var now := Time.get_ticks_msec()
	if now >= _next_msec:
		_next_msec = now + REFRESH_MSEC
		_offsets = compute(unit.get_tree().get_nodes_in_group(Const.GROUP_UNITS), SettlementBounds.hq_x(unit.get_tree()))
	return _offsets.get(unit.get_instance_id(), Vector2.ZERO)

## Kimlik -> kayma. `units` içindeki duran, görünen askerler sayılır.
static func compute(units: Array, center_x: float) -> Dictionary:
	var out := {}
	for side: float in [-1.0, 1.0]:
		var row: Array[Unit] = []
		for n: Node in units:
			var u := n as Unit
			if u != null and u.role == Const.ROLE_SOLDIER and u.visible and u.is_alive() and absf(u.velocity.x) < STAND_SPEED \
					and (u.global_position.x >= center_x) == (side > 0.0):
				row.append(u)
		row.sort_custom(func(a: Unit, b: Unit) -> bool:
			var da := absf(a.global_position.x - center_x)
			var db := absf(b.global_position.x - center_x)
			return a.get_instance_id() < b.get_instance_id() if is_equal_approx(da, db) else da > db)
		var last := INF
		var front := false
		for u in row:
			var d := (u.global_position.x - center_x) * side
			var shown := maxf(minf(d, last - GAP), d - MAX_SHIFT)
			# Yalnız sıkışan asker derinlik değiştirir; tek duran yerinde kalır.
			front = not front if last - d < GAP * 2.0 else false
			out[u.get_instance_id()] = Vector2(roundf((shown - d) * side), DEPTH if front else 0.0)
			last = shown
	_spread_others(units, out)
	return out

## Duran köylü ve öteki roller: birbirine `OTHERS_NEAR`den yakın duranlar ortalarının çevresinde `OTHERS_GAP` arayla
## açılır, bir önde bir arkada çizilir.
static func _spread_others(units: Array, out: Dictionary) -> void:
	var row: Array[Unit] = []
	for n: Node in units:
		var u := n as Unit
		if u != null and u.role != Const.ROLE_SOLDIER and u.visible and u.is_alive() and absf(u.velocity.x) < STAND_SPEED:
			row.append(u)
	row.sort_custom(func(a: Unit, b: Unit) -> bool:
		return a.get_instance_id() < b.get_instance_id() if absf(a.global_position.x - b.global_position.x) < 1.0 else a.global_position.x < b.global_position.x)
	var i := 0
	while i < row.size():
		var j := i + 1
		while j < row.size() and row[j].global_position.x - row[j - 1].global_position.x < OTHERS_NEAR:
			j += 1
		if j - i > 1:
			var mid := (row[i].global_position.x + row[j - 1].global_position.x) * 0.5
			for k in range(i, j):
				var want := mid + (k - i - (j - i - 1) * 0.5) * OTHERS_GAP
				out[row[k].get_instance_id()] = Vector2(clampf(roundf(want - row[k].global_position.x), -OTHERS_MAX, OTHERS_MAX), OTHERS_DEPTH if (k - i) % 2 == 1 else 0.0)
		i = j

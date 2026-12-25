class_name CrowdSpread
## Üst üste binen birlikler sayılabilsin diye yalnız çizimlerine verilen kaydırma. Gerçek konum, menzil ve hedef
## seçimi değişmez. `CharacterAnimator` uygular; lider sıraya girmez, her zaman önde çizilir.
## - Duran askerler (ateş ederken de): her yanda en dıştaki yerinde kalır, arkasındakiler Karargâh'a doğru `GAP`
##   arayla dizilir. Çizim gerçek yerinden en çok `MAX_SHIFT` kayar; sığmayan kalabalıkta aralık `GAP_MIN`e kadar daralır.
## - Duran köylüler ve aynı yöne yürüyenler: birbirine `NEAR`den yakın olanlar ortalarının çevresinde açılır.
## Sıra bir önde bir arkadadır; arkadakiler biraz koyudur (`is_back`). Sıralama son çizilen yere göre yapılır: iki kişi
## yan yana yürürken yer değiştirip durmaz.

const GAP := 16.0
const GAP_MIN := 9.0
const MAX_SHIFT := 80.0
## Öndeki sıranın aşağı kayması (px).
const DEPTH := 4.0
## Kaymaya geçiş hızı (px/sn).
const SPEED := 40.0
## Duran köylüler ve yürüyenler: sayılır yakınlık, aradaki açıklık, en büyük kayma, öndekinin aşağı kayması (px).
const NEAR := 13.0
const OTHERS_GAP := 15.0
const OTHERS_MAX := 30.0
const OTHERS_DEPTH := 2.0
## Lidere bu kadar yakın çizilen birlik arka sıradadır.
const LEADER_CLEAR := 14.0
const REFRESH_MSEC := 200
## Bu hızın altındaki birlik duruyordur.
const STAND_SPEED := 2.0

static var _offsets := {}
static var _back := {}
static var _next_msec := 0

## Birliğin çizim kayması; sıkışmamışsa sıfır.
static func offset_of(unit: Node2D) -> Vector2:
	var now := Time.get_ticks_msec()
	if now >= _next_msec:
		_next_msec = now + REFRESH_MSEC
		var leader := unit.get_tree().get_first_node_in_group(Const.GROUP_PLAYER) as Node2D
		_offsets = compute(unit.get_tree().get_nodes_in_group(Const.GROUP_UNITS), SettlementBounds.hq_x(unit.get_tree()),
				leader.global_position.x if leader != null else NAN, _offsets)
	return _offsets.get(unit.get_instance_id(), Vector2.ZERO)

## Kalabalığın arka sırasında mı (son hesaba göre).
static func is_back(unit: Node2D) -> bool:
	return _back.has(unit.get_instance_id())

## Kimlik -> kayma. `shown_before`: önceki hesabın sonucu (sıra kararlı kalsın diye).
static func compute(units: Array, center_x: float, leader_x := NAN, shown_before := {}) -> Dictionary:
	var out := {}
	_back = {}
	var left: Array[Unit] = []
	var right: Array[Unit] = []
	var idle: Array[Unit] = []
	var going_left: Array[Unit] = []
	var going_right: Array[Unit] = []
	for n: Node in units:
		var u := n as Unit
		if u == null or not u.visible or not u.is_alive():
			continue
		if absf(u.velocity.x) >= STAND_SPEED:
			(going_left if u.velocity.x < 0.0 else going_right).append(u)
		elif u.role != Const.ROLE_SOLDIER:
			idle.append(u)
		else:
			(right if u.global_position.x >= center_x else left).append(u)
	_line_up(left, center_x, -1.0, out)
	_line_up(right, center_x, 1.0, out)
	for row: Array[Unit] in [idle, going_left, going_right]:
		_open_up(row, out, shown_before)
	if not is_nan(leader_x):
		for n: Node in units:
			var u := n as Unit
			if u != null and absf(u.global_position.x + (out.get(u.get_instance_id(), Vector2.ZERO) as Vector2).x - leader_x) < LEADER_CLEAR:
				_back[u.get_instance_id()] = true
				if out.has(u.get_instance_id()):
					out[u.get_instance_id()].y = 0.0
	return out

## Duran askerler: dıştan içe.
static func _line_up(row: Array[Unit], center_x: float, side: float, out: Dictionary) -> void:
	if row.is_empty():
		return
	row.sort_custom(func(a: Unit, b: Unit) -> bool:
		var da := absf(a.global_position.x - center_x)
		var db := absf(b.global_position.x - center_x)
		return a.get_instance_id() < b.get_instance_id() if is_equal_approx(da, db) else da > db)
	var outer := absf(row[0].global_position.x - center_x)
	var crowd := row.filter(func(u: Unit) -> bool: return outer - absf(u.global_position.x - center_x) < MAX_SHIFT).size()
	var gap := clampf(MAX_SHIFT / maxf(crowd - 1.0, 1.0), GAP_MIN, GAP)
	var last := INF
	var front := false
	for i in row.size():
		var u := row[i]
		var d := (u.global_position.x - center_x) * side
		var shown := maxf(minf(d, last - gap), d - MAX_SHIFT)
		# Yalnız sıkışan asker derinlik değiştirir; tek duran yerinde kalır.
		var tight := last - d < GAP * 1.5
		front = not front if tight else false
		out[u.get_instance_id()] = Vector2(roundf((shown - d) * side), DEPTH if front else 0.0)
		if front and i > 0 and not (out[row[i - 1].get_instance_id()] as Vector2).y > 0.0:
			_back[row[i - 1].get_instance_id()] = true
		elif tight and not front:
			_back[u.get_instance_id()] = true
		last = shown

## Duran köylüler ya da aynı yöne yürüyenler: yakın olanlar ortalarının çevresinde açılır.
static func _open_up(row: Array[Unit], out: Dictionary, before: Dictionary) -> void:
	row.sort_custom(func(a: Unit, b: Unit) -> bool:
		return a.global_position.x < b.global_position.x if absf(a.global_position.x - b.global_position.x) > 0.5 else a.get_instance_id() < b.get_instance_id())
	var i := 0
	while i < row.size():
		var j := i + 1
		while j < row.size() and row[j].global_position.x - row[j - 1].global_position.x < NEAR:
			j += 1
		if j - i > 1:
			var mid := (row[i].global_position.x + row[j - 1].global_position.x) * 0.5
			var pile := row.slice(i, j)
			var shown := func(u: Unit) -> float: return u.global_position.x + (before.get(u.get_instance_id(), Vector2.ZERO) as Vector2).x
			pile.sort_custom(func(a: Unit, b: Unit) -> bool:
				return a.get_instance_id() < b.get_instance_id() if absf(shown.call(a) - shown.call(b)) < 1.0 else shown.call(a) < shown.call(b))
			for k in pile.size():
				var u: Unit = pile[k]
				var want := mid + (k - (pile.size() - 1) * 0.5) * OTHERS_GAP
				out[u.get_instance_id()] = Vector2(clampf(roundf(want - u.global_position.x), -OTHERS_MAX, OTHERS_MAX), OTHERS_DEPTH if k % 2 == 1 else 0.0)
				if k % 2 == 0:
					_back[u.get_instance_id()] = true
		i = j

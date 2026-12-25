extends "res://duel/mind/mind_base.gd"
## El jugador en los ensayos: un robot que invoca lo más fuerte, ataca lo que puede vencer, coloca
## una trampa por turno y la activa cuando le sirve. Si una carta le hace elegir, elige.

const TRAP_HOLE := 0x3ea
const TORRENTIAL := 0x591
const MIRROR_FORCE := 0x420
const WABOKU := 0x41f
const NEGATE_ATTACK := 0x3c0
const WIDESPREAD_RUIN := 0x2ad
const MAGIC_CYLINDER := 0x4be
const RAIGEKI := 0x150
const DARK_HOLE := 0x14f
const FEATHER_DUSTER := 0x29f
const HEAVY_STORM := 0x425

var _bot_step := 0
var _bot_from := 0
var _bot_to := -1
var _bot_asked := []            # lo último que le pidieron elegir
var _bot_tries := 0
var _bot_picked := false


func f583cf0() -> int:
	if (m.u8(0xa133f2) & 1) != 0:
		return super()
	match m.u8(0xa13439):
		0:
			f581e00()
			m.set_u8(0xa13439, 1)
		1:
			if not _bot_cast():
				m.set_u8(0xa13439, 2)
				_bot_set_trap()
		2:
			m.set_u8(0xa13439, 3)
			_bot_step = 0
			_bot_summon()
		3:
			if not _bot_position():
				m.set_u8(0xa13439, 4)
				m.set_u8(0xa1343d, 0)
		4:
			if m.u8(0xa1343d) == 0:
				if f571d30(0) == 0 or not _bot_attack():
					return 1
				m.set_u8(0xa1343d, 1)
				m.set_u16(0xa133f2, m.u16(0xa133f2) & 0x807f)
				m.set_u8(0xa133f4, 0)
			if f575e50(0) != 0:
				m.set_u8(0xa13439, 6)
		_:
			return 1
	return 0


## «¿Activas una carta en respuesta?». Aquí no hay ratón: el robot elige la carta él mismo o dice
## que no, sin abrir la ventana.
func f569c30() -> int:
	var asked := m.u8(0xa16091) in [0, 1] and (m.u16(0xa16092) & 0x10) == 0
	var done := super()
	if not asked or m.u8(0xa16091) != 2:
		return done
	m.set_u8(0xa0fb08, 0)
	for z in range(5, 10):
		var index := m.u16(DuelMem.zone(0, z)) & 0xfff
		if index != 0 and f551990(index) > 1 and f5691b0(0xa160aa, 0, z) != 0 and _bot_answers(f401a70(index) & 0xffff):
			m.set_u16(0xa16092, (m.u16(0xa16092) & ~0xf) | z)
			m.set_u8(0xa16091, 201)
			return 0
	m.set_u8(0xa16091, 0xf0)
	return 0


## Lo mismo para responder a una carta de Kaiba: siempre que no.
func f53bd50(effect: int, p: int) -> int:
	var done := super(effect, p)
	if p != 0 or m.u8(0xa16090) != 2 or m.u8(0xa0fb08) == 0:
		return done
	m.set_u8(0xa0fb08, 0)
	return 1


## Trampas que el robot sabe activar.
func _bot_answers(id: int) -> bool:
	if (m.u8(0xa133f2) & 1) == 0:
		return false
	match id:
		TRAP_HOLE:
			return true
		TORRENTIAL:
			return f5431b0(1) > f5431b0(0)
		MIRROR_FORCE, WABOKU, NEGATE_ATTACK, WIDESPREAD_RUIN, MAGIC_CYLINDER:
			if (m.u16(0xa160ac) & 0xfc00) != 0x4000:
				return false
			var attack := f547c60(1, m.u8(0xa160b0 + 1))
			var target := m.u8(0xa160b0 + 3)
			if target > 4 or not _monster(0, target):
				return attack >= 1000 or attack >= m.u16(DuelMem.pl(0))
			return attack >= (f547c80(0, target) if (_marks(0, target) & 1) != 0 else f547c60(0, target))
	return false


## Una magia de la mano que tampoco pide elegir.
func _bot_cast() -> bool:
	var rivals := f5431b0(1)
	var traps := f543b40(1)
	return (rivals > 0 and _bot_activate(RAIGEKI)) or (rivals > f5431b0(0) and _bot_activate(DARK_HOLE)) \
		or (traps > 0 and _bot_activate(FEATHER_DUSTER)) or (traps > f543b40(0) and _bot_activate(HEAVY_STORM))


func _bot_activate(id: int) -> bool:
	var hand := f57d2c0(0, id)
	var slot := f543570(0)
	if hand < 0 or slot < 0:
		return false
	var index := f401ad0(id)
	var effect := m.local(20)
	m.clear(effect, 20)
	m.set_u16(effect, index)
	m.set_u32(effect + 2, 0xb0)
	if f551a40(effect, 0, 1) == 0 or f5435a0(0, index) == 0:
		return false
	issue((m.u16(0xa133f2) << 15) | 0xc5, id, (hand << 4) | (slot & 0xf) | 0x100, 0)
	f53baa0(((slot & 0x1f) | 0x20) << 16 | index, 0)   # sin el bit 31: la activa el jugador
	return true


func _bot_set_trap() -> void:
	var slot := f543570(0)
	if slot < 0:
		return
	for hand in m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N):
		var index := m.u16(DuelMem.pl(0) + DuelMem.P_HAND + hand * 4) & 0xfff
		if ctype(index) == 0x15:
			f56e0b0(0)
			issue((m.u16(0xa133f2) << 15) | 0xc5, f401a70(index), (hand << 4) | (slot & 0xf), 0)
			return


func _monster(p: int, z: int) -> bool:
	return (m.u32(DuelMem.zone(p, z)) & 0xfff) != 0


func _marks(p: int, z: int) -> int:
	return m.u8(DuelMem.zone(p, z) + 6) & 3


func _best_rival() -> int:
	var best := 0
	for z in 5:
		if _monster(1, z) and _marks(1, z) == 2:
			best = maxi(best, f547c60(1, z))
	return best


func _bot_weakest(skip := -1) -> int:
	var best := -1
	for z in 5:
		if z != skip and _monster(0, z) and f544210(0, z) != 0 and (best < 0 or f547c60(0, z) < f547c60(0, best)):
			best = z
	return best


func _bot_summon() -> void:
	if f57ce60(0) == 0 or (m.u8(DuelMem.pl(0) + 8) & 0x10) != 0:
		return
	var best := -1
	var score := -1
	var packed := 0
	var slot := 0
	for i in m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N):
		var index := m.u16(DuelMem.pl(0) + DuelMem.P_HAND + i * 4) & 0xfff
		if f57a490(0, index) == 0 or f5421c0(index) != 0:
			continue
		var level := f4457d0(index)
		var atk := f445810(index)
		var cost := 0
		var at := f543360(0)
		if level > 4:
			var first := _bot_weakest()
			if first < 0 or f547c60(0, first) >= atk - 400:
				continue
			at = first
			cost = first | 0x90
			if level > 6:
				var second := _bot_weakest(first)
				if second < 0 or f547c60(0, second) >= atk:
					continue
				cost = (second << 8) | first | 0x9090
		elif at < 0:
			continue
		var worth := maxi(atk, f445850(index) - 300)
		if worth > score:
			best = i
			score = worth
			packed = cost
			slot = at
	if best < 0:
		return
	var strength := f445810(m.u16(DuelMem.pl(0) + DuelMem.P_HAND + best * 4) & 0xfff)
	f57c800(0, best, slot, packed, int(strength >= 1000 and (strength >= _best_rival() or f5431b0(1) == 0)))


func _bot_position() -> bool:
	while _bot_step < 5:
		var z := _bot_step
		_bot_step += 1
		if f544100(0, z) == 0:
			continue
		var marks := _marks(0, z)
		var strong: bool = f547c60(0, z) >= _best_rival() or f5431b0(1) == 0
		if (marks & 2) == 0:
			if f56e600(0) != 0 and (strong or (f5431b0(1) > 0 and f541d10(f401a70(m.u16(DuelMem.zone(0, z)) & 0xfff), 0) != 0)):
				f57cad0(0, z)
				return true
		elif strong == ((marks & 1) != 0):
			f54d420(0, z, 0, 0, 1)
			return true
	return false


## Empieza por el atacante más flojo que gane algo, y contra lo más fuerte que pueda vencer.
func _bot_attack() -> bool:
	var own := []
	for z in 5:
		if f571810(0, z, 1) != 0:
			own.append([f547c60(0, z), z])
	own.sort()
	for pair in own:
		var atk: int = pair[0]
		_bot_from = pair[1]
		_bot_to = -1
		if f5431b0(1) == 0:
			return true
		var best := -1
		for z in 5:
			if not _monster(1, z):
				continue
			var worth := 0
			match _marks(1, z):
				0, 2:
					var other := f547c60(1, z)
					if atk < other or (atk == other and atk < 1500):
						continue
					worth = other + 1000
				3:
					worth = f547c80(1, z)
					if atk <= worth:
						continue
				1:
					if atk < 1400:   # tapado: no sabe qué hay
						continue
					worth = 600
			if worth > best:
				best = worth
				_bot_to = z
		if best >= 0:
			return true
	return false


func f572100(p: int) -> int:
	if p != 0 or m.u8(0xa133f4) != 1:
		return super(p)
	m.set_u16(0xa114c0, m.u16(0xa114c0) & 0xfffe)
	if _bot_attack():
		m.set_u16(0xa114c0, ((_bot_from & 7) << 8) | (m.u16(0xa114c0) & 0xf8cf))
		return 1
	m.set_u8(0xa133f4, 0)
	m.set_u16(0xa133f2, (m.u16(0xa133f2) & 0x867f) | 0x600)
	return 0


func f572340(p: int) -> int:
	if p != 0:
		return super(p)
	var flags := (m.u32(0xa114c0) & ~2) | 2
	var from := (flags >> 8) & 7
	m.set_u32(0xa114c0, flags)
	if f5431b0(1) == 0:
		m.set_u32(0xa114c0, flags | 4)
		return _m_battle_direct(0, from)
	if not _bot_attack() or _bot_from != from or _bot_to < 0:
		issue(0x35, from, 1, 0)
		m.set_u8(0xa133f4, 0)
		m.set_u16(0xa133f2, (m.u16(0xa133f2) & 0x80ff) | 0x80)
		m.set_u16(0xa1195a, m.u16(0xa1195a) | (1 << from))
		return 0
	m.set_u32(0xa114c0, (flags & ~0x3800) | (_bot_to << 11))
	issue(0x33, from, _bot_to, 2)
	return 1

# --- Cartas que hacen elegir al jugador (Share the Pain y otras) ------------------------------

## «Elige una carta»: de Kaiba, la más fuerte; de las suyas, la más floja. Si el motor no la
## acepta, en el fotograma siguiente ofrece la que va detrás.
func f57a060(mask: int) -> int:
	var found := []
	for p in 2:
		for at: Array in [[0, 5], [5, 5], [10, 1], [11, m.u8(DuelMem.pl(p) + DuelMem.P_HAND_N)]]:
			for i in at[1]:
				if f579630(p, at[0], i, mask) != 0:
					found.append([_bot_wish(p, at[0], i), p, at[0], i])
	_bot_picked = not found.is_empty()
	if not _bot_picked:
		return 0
	found.sort()
	_bot_tries = _bot_tries + 1 if _bot_asked == [mask, executed] else 0
	_bot_asked = [mask, executed]
	var pick: Array = found[_bot_tries % found.size()]
	m.set_u32(0xa161a4, pick[1])
	m.set_u32(0xa161a8, pick[2])
	m.set_u32(0xa161ac, pick[3])
	return 1


## El clic sobre lo que acaba de elegir.
func f579890() -> int:
	return 1 if _bot_picked else super()


## Lo primero que da, o quita, es lo de número más bajo.
func _bot_wish(p: int, place: int, i: int) -> int:
	var worth := 1500
	if place == 0:
		worth = f547c60(p, i)
	elif place == 11:
		var index := m.u16(DuelMem.pl(p) + DuelMem.P_HAND + i * 4) & 0xfff
		worth = f445810(index) if ctype(index) < 0x15 else 1500
	return worth if p == 0 else -worth

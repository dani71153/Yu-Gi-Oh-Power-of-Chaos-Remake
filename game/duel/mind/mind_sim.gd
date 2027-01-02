extends "res://duel/mind/mind_robot.gd"
## Un duelo de ensayo: copia la mesa, reparte de nuevo lo que Kaiba no puede ver, juega la
## prueba y sigue hasta acabar su turno siguiente. Al jugador lo lleva un robot (mind_robot.gd).
## No tiene ventanas ni animaciones y vive en su propio hilo.

const Memory := preload("res://duel/mind/mind_mem.gd")
const Mailbox := preload("res://core/duel_animation_mailbox.gd")
const Eval := preload("res://duel/mind/mind_eval.gd")
const TURNS := 3                # lo que queda del turno de Kaiba, el del jugador y otro de Kaiba
const FRAME_LIMIT := 2500
const TRAPS := 0.7               # lo que alguien coloca tapado suele ser una trampa y no una magia
const STUCK := 8                # fotogramas quietos: el motor espera un clic del jugador
## Lo que no se copia: la escena, la red y los registros.
const NOT_COPIED := ["m", "rng", "cards", "animation_mailbox", "net", "events", "recorded", "invoke_log",
	"_original_arities", "manual_zones", "manual_draw", "plan", "plan_key", "_changes", "_changing"]

var stopped := Callable()       # true = dejar de jugar ya
var frames := 0
var _dice := RandomNumberGenerator.new()
var mem: Memory
var _memo := {}                 # lo calculado para la mesa de ahora
var _memo_stamp := -1
var _memo_turn := 0
var _saved := []                # la mesa guardada por f57e8d0, con lo suyo calculado
var _settled := -1              # mesa en la que los efectos continuos ya no cambian nada
var _undecided := -1            # mesa en la que nadie ha ganado


func _init(tables: CardTables = null) -> void:
	super(tables)
	mem = Memory.new()
	m = mem
	animation_mailbox = Mailbox.new(m)


## Foto de un duelo en marcha. Se hace en el hilo del juego; después nadie la modifica.
static func photo(duel: Duel, names: PackedStringArray) -> Dictionary:
	var values := {}
	for key in names:
		var v: Variant = duel.get(key)
		values[key] = v.duplicate(true) if v is Array or v is Dictionary else v
	return {"bytes": duel.m.bytes.duplicate(), "stack": duel.m._stack_top, "values": values,
		"quiet": duel.get("_quiet") == true, "casting": duel.get("_casting") == true,
		"aim": [duel.get("_aim"), duel.get("_spare")] if duel.get("_aim") is Array else [[], []],
		"arities": duel._original_arities, "cards": duel.cards}


static func copied_names(duel: Duel) -> PackedStringArray:
	var names := PackedStringArray()
	for p in Duel.new(duel.cards).get_property_list():
		if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) == 0 or p.name in NOT_COPIED:
			continue
		var v: Variant = duel.get(p.name)
		if not (v is Object or v is Callable):
			names.append(p.name)
	return names


func restore(from: Dictionary) -> void:
	m.bytes = from.bytes.duplicate()   # sin esto todas las pruebas escriben en la misma foto
	m._stack_top = from.stack
	mem.touch()
	for key: String in from.values:
		var v: Variant = from.values[key]
		set(key, v.duplicate(true) if v is Array or v is Dictionary else v)
	if not from.arities.is_empty():
		_original_arities = from.arities
	events.clear()
	recorded.clear()
	plan = {}
	_changes = []
	_changing = false
	_quiet = from.quiet
	_casting = from.casting
	_aim = from.get("aim", [[], []])[0].duplicate()
	_spare = from.get("aim", [[], []])[1].duplicate()
	_choosing = false
	_cast_key = 0
	_bot_step = 0
	# Los dos lados sin persona: el turno de la CPU es el estado 8 de una partida normal y el 2 aquí.
	# El turno del jugador son los estados 2 a 7, que aquí son los pasos 0 a 5 de ese mismo estado.
	if (m.u32(0xa114b4) & 0x200) == 0:
		var state := m.u8(0xa16180)
		if state >= 2 and state <= 7:
			m.set_u8(0xa13438, state - 2)
			if state == 5:
				var battle := m.u8(0xa133fc) == 0x15
				m.set_u8(0xa13439, 4 if battle else (3 if (m.u16(0xa133f2) >> 1) & 7 < 4 else 6))
				m.set_u8(0xa1343d, int(battle))
				m.set_u16(0xa133fc, 0)
		if state >= 2 and state <= 8:
			m.set_u8(0xa16180, 2)
		f53db10(1)


## Baraja lo que Kaiba no puede saber: tu mano, tu deck, tus cartas boca abajo y el orden del
## suyo. Sabe qué cartas te quedan, no dónde están.
func deal(seed_value: int) -> void:
	_dice.seed = seed_value
	rng.holdrand = _dice.randi() & 0xffffffff
	var free: Array[int] = []       # direcciones de tu mano y tu deck
	var hidden: Array[int] = []     # zonas con una carta tuya boca abajo
	for i in m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N):
		free.append(DuelMem.pl(0) + DuelMem.P_HAND + i * 4)
	for i in m.u8(DuelMem.pl(0) + DuelMem.P_DECK_N):
		free.append(DuelMem.pl(0) + DuelMem.P_DECK + i * 4)
	for z in 10:
		var zone := DuelMem.zone(0, z)
		if (m.u32(zone) & 0xfff) != 0 and (m.u8(zone + 6) & 2) == 0:
			hidden.append(zone)
	var pool: Array[int] = []
	for at in free + hidden:
		pool.append(m.u32(at) & 0xfff)
	_shuffle(pool)
	for zone in hidden:
		var shape := _shape(m.u32(zone) & 0xfff)
		var trap := shape == 0 and _dice.randf() < TRAPS and pool.any(func(index: int) -> bool: return ctype(index) == 0x15)
		for i in pool.size():
			if _shape(pool[i]) == shape and (not trap or ctype(pool[i]) == 0x15):
				_put(zone, pool[i])
				pool.remove_at(i)
				break
	for i in free.size():
		_put(free[i], pool[i])
	var own: Array[int] = []
	var deck := DuelMem.pl(1) + DuelMem.P_DECK
	for i in m.u8(DuelMem.pl(1) + DuelMem.P_DECK_N):
		own.append(m.u32(deck + i * 4) & 0xfff)
	_shuffle(own)
	for i in own.size():
		_put(deck + i * 4, own[i])


## Lo que se ve de una carta tapada: si es monstruo, los sacrificios que costó; si no, nada.
func _shape(index: int) -> int:
	if ctype(index) >= 0x15:
		return 0
	var level := f4457d0(index)
	return 1 if level < 5 else (2 if level < 7 else 3)


func _put(at: int, index: int) -> void:
	m.set_u32(at, (m.u32(at) & 0xfffff000) | index)


func _shuffle(list: Array[int]) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := _dice.randi_range(0, i)
		var v := list[i]
		list[i] = list[j]
		list[j] = v


## Juega una prueba y devuelve cómo acaba, de 0 a 1.
func rehearse(from: Dictionary, play: Dictionary, seed_value: int) -> float:
	restore(from)
	deal(seed_value)
	plan = play
	plan_key = table_key(int(play.kind))
	var last := m.u16(0xa133f0) + (TURNS if (m.u8(0xa133f2) & 1) != 0 else TURNS - 1)
	var done := -1
	var still := 0
	frames = 0
	while frames < FRAME_LIMIT and m.u16(0xa133f0) < last:
		if stopped.is_valid() and stopped.call():
			return 0.5
		frames += 1
		still = still + 1 if executed == done and not is_running() else 0
		done = executed
		set_frame_input(0x100 if still > STUCK else 0, 0, {}, -1)
		if still > STUCK:
			still = 0
		frame()
		if not dialog_open.is_empty():
			answer_dialog(1)
		if not list_open.is_empty():
			if int(list_open.get("mode", 0)) == 1:
				f4073a0(0)
			list_close(1)
			list_gone()
		if m.u8(0xa16180) != 2 or not unported_calls.is_empty():
			break
	if frames >= FRAME_LIMIT:
		return 0.0   # la mesa se queda esperando: esa jugada, nunca
	if m.u8(0xa16180) != 2 or m.u16(DuelMem.pl(0)) == 0 or m.u16(CPU) == 0:
		match winner():
			# Ganar antes vale un poco más, y perder más tarde también.
			2: return 1.0
			1: return 0.0
			3: return 0.3
	return clampf(Eval.value(self), 0.01, 0.99)


# --- Lo mismo que el motor, sin repetir cuentas ----------------------------------------------
# Cada función devuelve lo que su original; solo se ahorra calcularlo otra vez con la misma mesa.

func _known() -> Dictionary:
	var turn := m.u8(0xa133f2)
	if _memo_stamp != mem.stamp or _memo_turn != turn:
		_memo = {}
		_memo_stamp = mem.stamp
		_memo_turn = turn
	return _memo


## Cuántas copias de cada carta hay boca arriba. [activas de p0, de p1, monstruos de p0, de p1]:
## el motor lo pregunta cientos de veces por turno, casi siempre de cartas que no están.
func _in_play() -> Array:
	var known := _known()
	var faces: Array = known.get(0, [])
	if not faces.is_empty():
		return faces
	faces = [{}, {}, {}, {}]
	for p in 2:
		for z in 11:
			var zone := DuelMem.zone(p, z)
			var index := m.u16(zone) & 0xfff
			if index == 0 or (m.u8(zone + 6) & 2) == 0:
				continue
			var id := f401a70(index) & 0xffff
			if z < 5:
				faces[2 + p][id] = faces[2 + p].get(id, 0) + 1
			if (m.u8(zone + 0x8f) & 4) != 0 or (ctype(index) >= 0x15 and (m.u8(zone + 0x90) & 1) != 0):
				continue
			if (z < 5) == (ctype(f401ad0(id)) < 0x15):
				faces[p][id] = faces[p].get(id, 0) + 1
	known[0] = faces
	return faces


## ATK y DEF de verdad, con equipos y campo: [u16 +0, u8 +2, ATK, DEF].
func _strength(p: int, z: int) -> Array:
	var known := _known()
	var key := 0x10000 | ((p & 1) << 8) | z
	var stats: Array = known.get(key, [])
	if stats.is_empty():
		var out := m.local(12)
		super.f546470(p, z, out)
		stats = [m.u16(out), m.u8(out + 2), m.u32(out + 4), m.u32(out + 8)]
		known[key] = stats
	return stats


func f546470(p: int, z: int, out: int) -> int:
	var stats := _strength(p, z)
	m.set_u16(out, stats[0])
	m.set_u8(out + 2, stats[1])
	m.set_u32(out + 4, stats[2])
	m.set_u32(out + 8, stats[3])
	return 0


func f547c60(p: int, z: int) -> int:
	return _strength(p, z)[2]


func f547c80(p: int, z: int) -> int:
	return _strength(p, z)[3]


func f542f30(p: int, card_id: int) -> int:
	return _in_play()[p & 1].get(card_id & 0xffff, 0)


func f543010(p: int, card_id: int) -> int:
	return _in_play()[2 + (p & 1)].get(card_id & 0xffff, 0)


## Activar una magia: lo primero es tenerla, en la mano o colocada.
func f580370(id: int) -> int:
	var known := _known()
	var owned: Dictionary = known.get(1, {})
	if owned.is_empty():
		for i in m.u8(CPU + DuelMem.P_HAND_N):
			owned[f401a70(m.u16(CPU + DuelMem.P_HAND + i * 4) & 0xfff) & 0xffff] = true
		for z in range(5, 10):
			owned[f401a70(m.u16(DuelMem.zone(1, z)) & 0xfff) & 0xffff] = true
		known[1] = owned
	return super(id) if owned.has(id & 0xffff) else 0


func f571810(p: int, z: int, a3: int) -> int:
	var known := _known()
	var key := 0x40000000 | ((p & 1) << 8) | (z << 1) | int(a3 != 0)
	var able: int = known.get(key, -1)
	if able < 0:
		able = super(p, z, a3)
		known[key] = able
	return able


func f571c30(base: int, p: int, _a3: int, a4: int) -> int:
	var at := base + (p & 1) * DuelMem.PLAYER_SIZE
	var mask := 0
	var costs := f542f30(1, 0x42a) + f542f30(0, 0x42a)
	if f542f30(1 - p, 0x15b) == 0 and f542f30(0, 0x4ce) == 0 and f542f30(1, 0x4ce) == 0 \
			and m.u16(DuelMem.pl(p)) >= costs * 500:
		if a4 != 0:
			m.set_u16(at + 0x16, 0)
		for z in 5:
			if f571810(p, z, 1) != 0 and (a4 != 0 or ((1 << z) & m.u16(DuelMem.pl(p) + 0x16)) == 0):
				mask |= 1 << z
	m.set_u16(at + 0x14, mask)
	return 0


func f57e8d0() -> int:
	_known()
	_saved = [_memo, mem.stamp]
	return super()


func f57e8f0() -> int:
	super()
	_memo = _saved[0]
	mem.stamp = _saved[1]
	_memo_stamp = mem.stamp
	return 0


func f53b8b0() -> int:
	var state := (mem.stamp << 1) | (m.u8(0xa133f2) & 1)
	if _settled == state:
		return 0
	var queued := m.u16(DuelMem.QUEUE_COUNT)
	var busy := super()
	if busy == 0 and (mem.stamp << 1) | (m.u8(0xa133f2) & 1) == state and m.u16(DuelMem.QUEUE_COUNT) == queued:
		_settled = state
	return busy


func f53d730(force: int) -> int:
	var state := (mem.stamp << 8) | m.u8(0xa16180)
	if force == 0 and _undecided == state:
		return 0
	var over := super(force)
	if over == 0:
		_undecided = (mem.stamp << 8) | m.u8(0xa16180)
	return over


## El cursor del teclado: aquí no hay nadie.
func f5798a0() -> int:
	return 0


# --- Jugadas que merece la pena probar ------------------------------------------------------

## La primera es siempre la de la IA de siempre: solo se cambia por algo mejor.
func choices(from: Dictionary, kind: int) -> Array[Dictionary]:
	restore(from)
	var out: Array[Dictionary] = [{"kind": kind, "base": true}]
	match kind:
		SUMMON: _summon_choices(out)
		POSITIONS: _position_choices(out)
		ATTACK: _attack_choices(out)
		SPELL: _spell_choices(from, out)
		RESPONSE: _response_choices(out)
	return out


func _summon_choices(out: Array[Dictionary]) -> void:
	var none := {"kind": SUMMON, "hand": -1}
	var small := []        # [ATK, DEF, mano, efecto]
	var seen := {}
	var found: Array[Dictionary] = []
	for i in m.u8(CPU + DuelMem.P_HAND_N):
		var index := m.u16(CPU + DuelMem.P_HAND + i * 4) & 0xfff
		var id := f401a70(index)
		if seen.has(index) or f57a490(1, index) == 0 or f5421c0(index) != 0 or f57dbb0(2, id) != 0:
			continue
		seen[index] = true
		var level := f4457d0(index)
		if level < 5:
			if level > 0 and f543360(1) >= 0:
				small.append([f445810(index), f445850(index), i, f541d10(id, 0) != 0 or f541d10(id, 1) != 0])
			continue
		var first := f57ceb0(-1, 0)
		var tributes := [first]
		if level > 6:
			tributes.append(f57ceb0(first, 0))
		if -1 in tributes:
			continue
		for attack in [true, false]:
			found.append({"kind": SUMMON, "hand": i, "tributes": tributes, "attack": attack})
	# De los pequeños: los tres que más pegan en ataque, los dos que más aguantan y los de efecto.
	small.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in small.size():
		if i < 3 and small[i][0] > 0:
			found.append({"kind": SUMMON, "hand": small[i][2], "tributes": [], "attack": true})
	small.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	for i in small.size():
		if i < 2 or small[i][3]:
			found.append({"kind": SUMMON, "hand": small[i][2], "tributes": [], "attack": false})
	if not found.is_empty():
		out.append(none)
		out.append_array(found)


func _position_choices(out: Array[Dictionary]) -> void:
	var able := []
	for z in 5:
		if _monster(1, z) and f544100(1, z) != 0 and ((_marks(1, z) & 2) != 0 or f56e600(1) != 0):
			able.append(z)
	if able.is_empty():
		return
	if able.size() <= 3:
		for mask in 1 << able.size():
			var change := []
			for i in able.size():
				if (mask >> i) & 1:
					change.append(able[i])
			out.append({"kind": POSITIONS, "change": change})
		return
	out.append({"kind": POSITIONS, "change": []})
	out.append({"kind": POSITIONS, "change": able})
	for z in able:
		out.append({"kind": POSITIONS, "change": [z]})


func _attack_choices(out: Array[Dictionary]) -> void:
	if f5431b0(0) == 0:
		return   # sin nadie delante, la IA de siempre ya ataca con todos
	var found: Array[Dictionary] = []
	for a in 5:
		if f571810(1, a, 1) == 0:
			continue
		if f571600(1, a) != 0:
			found.append({"kind": ATTACK, "from": a, "to": -1})
			continue
		var atk := f547c60(1, a)
		for t in 5:
			if not _monster(0, t):
				continue
			var marks := _marks(0, t)
			if marks == 2 and f547c60(0, t) > atk or marks == 3 and f547c80(0, t) >= atk:
				continue
			found.append({"kind": ATTACK, "from": a, "to": t})
	if not found.is_empty():
		out.append({"kind": ATTACK, "from": -1, "to": -1})
		out.append_array(found)


func _response_choices(out: Array[Dictionary]) -> void:
	var seen := {}
	var found: Array[Dictionary] = []
	for z in _answers():
		var index := m.u16(DuelMem.zone(1, z)) & 0xfff
		if not seen.has(index):
			seen[index] = true
			found.append({"kind": RESPONSE, "zone": z})
	if not found.is_empty():
		out.append({"kind": RESPONSE, "zone": -1})
		out.append_array(found)


## Cada magia que el motor deja usar ahora, y guardarlas todas.
func _spell_choices(from: Dictionary, out: Array[Dictionary]) -> void:
	var ids: Array[int] = []
	for i in m.u8(CPU + DuelMem.P_HAND_N):
		ids.append(m.u16(CPU + DuelMem.P_HAND + i * 4) & 0xfff)
	for z in range(5, 10):
		if (m.u8(DuelMem.zone(1, z) + 6) & 2) == 0:
			ids.append(m.u16(DuelMem.zone(1, z)) & 0xfff)
	var seen := {}
	var found: Array[Dictionary] = []
	for index in ids:
		if ctype(index) != 0x16 or seen.has(index):
			continue
		seen[index] = true
		var id := f401a70(index) & 0xffff
		if _cast(id):
			found.append({"kind": SPELL, "cast": id})
			restore(from)
			for at in _targets(index):
				found.append({"kind": SPELL, "cast": id, "at": at})
		restore(from)
	if not found.is_empty():
		out.append({"kind": SPELL, "cast": -1})
		out.append_array(found)


## A quién puede apuntar una magia, si hay varios: del rival los que más pegan y una carta tapada;
## de los suyos, los dos mejores.
func _targets(index: int) -> Array:
	var row := f56e540(index)
	if row < 0 or effect_column(row, 0x8) == 0 or effect_column(row, 0x14) == 0:
		return []
	var effect := m.local(20)
	m.clear(effect, 20)
	m.set_u16(effect, index)
	m.set_u32(effect + 2, 0xb1)
	var out := []
	for p in 2:
		var found := []      # [valor, zona]
		var covered := false
		for z in 11:
			if (m.u32(DuelMem.zone(p, z)) & 0xfff) == 0 or f56e5b0(effect, p, z) == 0:
				continue
			if z > 4 and (m.u8(DuelMem.zone(p, z) + 6) & 2) == 0:
				if covered:
					continue
				covered = true
			found.append([_seen_atk(z) if p == 0 and z < 5 else _card_worth(p, 0 if z < 5 else 5, z), z])
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
		for pair: Array in found.slice(0, 3 if p == 0 else 2):
			out.append([p, pair[1]])
	return out if out.size() > 1 else []

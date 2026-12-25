extends Duel
## Un duelo cuya CPU sabe seguir una jugada ya decidida: qué magia usa o guarda, qué invoca, qué
## monstruos cambian de posición y quién ataca a quién. Sin jugada (o si la mesa ya no es la misma) decide como siempre.
## Lo heredan el duelo de ensayo (mind_sim.gd) y el de verdad (mind_duel.gd).

const SUMMON := 1
const POSITIONS := 2
const ATTACK := 3
const SPELL := 4
const RESPONSE := 5
const CPU := 0xa12698           # bloque del jugador 1

## {} o {"kind": ..., "base": true} = lo que decida la IA de siempre. Si no:
##   SUMMON     {"hand": i, "tributes": [zonas], "attack": bool}; "hand" -1 = no invocar
##   POSITIONS  {"change": [zonas]}
##   ATTACK     {"from": zona, "to": zona}; "to" -1 = directo; "from" -1 = no atacar más
##   SPELL      {"cast": id de la magia}; "cast" -1 = guardarlas todas por ahora
##   RESPONSE   {"zone": zona de la trampa}; "zone" -1 = no responder
var plan := {}
var plan_key := 0               # la mesa para la que se pensó (table_key)
var _changes := []
var _changing := false
var _quiet := false             # guarda sus magias hasta la siguiente decisión, como mucho este turno
var _cast_key := 0
var _casting := false           # la magia elegida está saliendo de la mano


## Qué toca decidir en este fotograma, o 0.
func decision() -> int:
	if (m.u8(0xa133f2) & 1) == 0:
		return 0
	var stage := m.u8(0xa1343d)
	match m.u8(0xa13439):
		1:
			if stage == 0 and not _casting and _has_spell():
				return SPELL
		2, 5:
			if stage == AFTER_SUMMON:
				return SPELL if m.u8(0xa1343a) == 0 and _has_spell() else 0
			if stage in [0, 10] and (m.u8(CPU + 8) & 0x10) == 0 and f56e600(1) != 0 and f57ce60(1) != 0:
				return SUMMON
		3:
			if stage == 1 and m.u8(0xa1343a) == 0 and (m.u8(CPU + 7) & 0x20) == 0:
				return POSITIONS
		4:
			if m.u16(0xa133f0) != 0 and (stage == 0 or (((m.u16(0xa133f2) >> 7) & 0xff) == 1 and m.u8(0xa133f4) == 1)):
				return ATTACK
	return 0


## Huella de lo que importa para decidir. La jugada solo vale mientras no cambie.
func table_key(kind: int) -> int:
	var seen := PackedInt32Array([kind, m.u16(0xa133f0), m.u8(0xa13439)])
	for p in 2:
		var at := DuelMem.pl(p)
		seen.append(m.u16(at))
		seen.append(m.u8(at + DuelMem.P_HAND_N))
		for z in 11:
			var zone := DuelMem.zone(p, z)
			seen.append(m.u32(zone) & 0xfff)
			seen.append(m.u16(zone + 6) & 3)
	if kind == ATTACK:
		seen.append(m.u16(CPU + 0x16))   # quién ha atacado ya
	elif kind == RESPONSE:
		seen.append(m.u16(0xa160ac) >> 10)   # a qué responde y quién ataca a quién
		seen.append(m.u32(0xa160b0))
	return hash(seen)


func _planned(kind: int) -> bool:
	return not plan.is_empty() and int(plan.kind) == kind and not plan.has("base") and plan_key == table_key(kind)


## ¿Tiene alguna magia que pueda usar en su turno, en la mano o colocada?
func _has_spell() -> bool:
	for i in m.u8(CPU + DuelMem.P_HAND_N):
		if ctype(m.u16(CPU + DuelMem.P_HAND + i * 4) & 0xfff) == 0x16:
			return true
	for z in range(5, 10):
		var zone := DuelMem.zone(1, z)
		if ctype(m.u16(zone) & 0xfff) == 0x16 and (m.u8(zone + 6) & 2) == 0:
			return true
	return false


func f581e00() -> int:
	if (m.u8(0xa133f2) & 1) != 0:
		_quiet = false
	return super()


## Las trampas colocadas que ahora podría activar. Solo cuando el motor se lo pregunta.
func _answers() -> Array[int]:
	var zones: Array[int] = []
	if m.u8(0xa16091) == 200 and (m.u16(0xa16092) & 0x10) != 0:
		for z in range(5, 10):
			var index := m.u16(DuelMem.zone(1, z)) & 0xfff
			if index != 0 and f551990(index) > 1 and f5691b0(0xa160aa, 1, z) != 0 and f551230(1, index) < m.u16(CPU):
				zones.append(z)
	return zones


func f569c30() -> int:
	if m.u8(0xa16091) != 200 or (m.u16(0xa16092) & 0x10) == 0 or not _planned(RESPONSE):
		return super()
	var zone := int(plan["zone"])
	if zone < 0 or f5691b0(0xa160aa, 1, zone) == 0:
		m.set_u8(0xa16091, 0xf0)
		return 0
	m.set_u16(0xa16092, (m.u16(0xa16092) & ~0xf) | zone)
	m.set_u8(0xa16091, 201)
	return 0


## Las magias de antes de invocar.
func f582360() -> int:
	if (m.u8(0xa133f2) & 1) == 0:
		return super()
	if _casting:
		_cast_step()
		return 0
	if decision() != SPELL:
		return super()
	if not _planned(SPELL):
		_quiet = false
		return super()
	if int(plan["cast"]) < 0:
		_quiet = true
		m.set_u8(0xa1343d, 3)   # sus invocaciones propias sí
		return 0
	_cast_planned()
	return 0


## Las de después de invocar, con el monstruo ya en la mesa.
func _ai_spells() -> int:
	if decision() != SPELL:
		return super()
	if not _planned(SPELL):
		_quiet = false
		return super()
	if int(plan["cast"]) < 0:
		_quiet = true
		return 1
	_cast_planned()
	_casting = false   # aquí la IA de siempre ya sabe terminar de sacarla
	return 0


## Si no sale, o la mesa sigue igual después de sacarla, decide la IA de siempre: nunca en bucle.
func _cast_planned() -> void:
	if _cast_key == plan_key or not _cast(int(plan["cast"])):
		plan = {"kind": SPELL, "base": true}
	_cast_key = plan_key


## Saca una magia como lo hace la IA de siempre, que elige ella el objetivo.
func _cast(id: int) -> bool:
	var stage := m.u8(0xa1343d)
	m.set_u8(0xa1343d, AFTER_SUMMON)   # Megamorph solo sale en este paso
	m.set_u8(0xa1343a, 0)
	_quiet = false
	var done := f580370(id) != 0
	m.set_u8(0xa1343d, stage)
	_casting = done and m.u8(0xa1343a) == 200
	return done


func _cast_step() -> void:
	if m.u8(0xa1343a) == 200:
		_o_prepare_hand_effect()
		m.set_u8(0xa1343a, 201)
	f570040(int(f542f30(0, 0x49c) == 0 and f542f30(1, 0x49c) == 0), 0, 0)
	if (m.u8(0xa13408) & 2) == 0:
		m.set_u8(0xa1343a, 0)
		_casting = false


func f580370(id: int) -> int:
	return 0 if _quiet else super(id)


func f583250() -> int:
	var stage := m.u8(0xa1343d)
	if not (stage in [0, 10]) or decision() != SUMMON or not _planned(SUMMON):
		return super()
	if int(plan.hand) >= 0:
		_summon(plan)
		return 1
	if stage == 10:
		return 1
	m.set_u8(0xa1343d, 10 if m.u16(0xa133f0) == 0 else 1)   # sus efectos y magias, y no invoca
	return 0


func _summon(play: Dictionary) -> void:
	var tributes: Array = play.tributes
	var packed := 0
	if tributes.size() == 1:
		packed = tributes[0] | 0x90
	elif tributes.size() == 2:
		packed = (tributes[1] << 8) | tributes[0] | 0x9090
	f57c800(1, play.hand, f543360(1) if tributes.is_empty() else tributes[0], packed, int(play.attack))


func f583840() -> int:
	if m.u8(0xa1343d) != 1:
		_changing = false
		return super()
	if m.u8(0xa1343a) == 0 and _planned(POSITIONS):
		_changes = plan.change.duplicate()
		_changing = true
	if not _changing:
		return super()
	if _changes.is_empty():
		_changing = false
		m.set_u8(0xa1343d, 2)
		return 0
	m.set_u8(0xa1343a, 1)
	var slot: int = _changes.pop_front()
	if f544100(1, slot) != 0:
		if (m.u8(DuelMem.zone(1, slot) + 6) & 2) != 0:
			f54d420(1, slot, 0, 0, 1)
		elif f56e600(1) != 0:
			f57cad0(1, slot)
	return 0


## El ataque elegido, en el formato de FUN_0057e540.
func f57eb90(flip: int) -> int:
	if flip != 0 or m.u8(0xa13439) != 4 or not _planned(ATTACK):
		return super(flip)
	var from := int(plan.from)
	if from < 0:
		return 0
	var to := int(plan.to)
	m.set_u16(0xa1344c, (from << 4) | (6 if to < 0 else 0xc | (to << 7)))
	m.set_u16(0xa1344e, 0)
	m.set_u16(0xa13450, 0)
	return 1

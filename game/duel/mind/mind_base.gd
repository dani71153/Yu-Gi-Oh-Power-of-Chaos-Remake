extends Duel
## Un duelo cuya CPU sabe seguir una jugada ya decidida: qué invoca, qué monstruos cambian de
## posición y quién ataca a quién. Sin jugada (o si la mesa ya no es la misma) decide como siempre.
## Lo heredan el duelo de ensayo (mind_sim.gd) y el de verdad (mind_duel.gd).

const SUMMON := 1
const POSITIONS := 2
const ATTACK := 3
const CPU := 0xa12698           # bloque del jugador 1

## {} o {"kind": ..., "base": true} = lo que decida la IA de siempre. Si no:
##   SUMMON     {"hand": i, "tributes": [zonas], "attack": bool}; "hand" -1 = no invocar
##   POSITIONS  {"change": [zonas]}
##   ATTACK     {"from": zona, "to": zona}; "to" -1 = directo; "from" -1 = no atacar más
var plan := {}
var plan_key := 0               # la mesa para la que se pensó (table_key)
var _changes := []
var _changing := false


## Qué toca decidir en este fotograma, o 0.
func decision() -> int:
	if (m.u8(0xa133f2) & 1) == 0:
		return 0
	var stage := m.u8(0xa1343d)
	match m.u8(0xa13439):
		2, 5:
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
	return hash(seen)


func _planned(kind: int) -> bool:
	return not plan.is_empty() and int(plan.kind) == kind and not plan.has("base") and plan_key == table_key(kind)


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

class_name DuelAi
extends DuelPortO
## Añadidos a la IA de la CPU (no existen en el original). Solo actúan con FAIR_SMART: sin ese
## bit, cada función devuelve exactamente lo que decide el porte. Enseñan a usar las cartas
## que la IA original lleva en el mazo y casi nunca juega (ver docs/TRAMPAS_DE_LA_CPU.md).

const CHANGE_OF_HEART := 0x403
const STOP_DEFENSE := 0x13f
const DRAGON_JAR := 0x148
const DE_SPELL := 0x3f1
const REVERSE_TRAP := 0x2b0
const CASTLE_WALLS := 0x3f8
const DRAGON := 1
const EQUIP_FIRST := 300        # Legendary Sword ... Power of Kaishin
const EQUIP_LAST := 327
const EQUIP_BONUS := 300
const MEGAMORPH := 0x290
const SNATCH_STEAL := 0x42c
const MESMERIC_CONTROL := 0x3ca
const BLOCK_ATTACK := 0x413
## Kaiba: lo que suman los equipos que no dan 300 (Axe of Despair, Black Pendant, Horn of the
## Unicorn, Malevolent Nuzzler, Sword of Deep-Seated y Stim-Pack).
const KAIBA_EQUIPS := {0x12f: 1000, 0x136: 500, 0x139: 700, 0x140: 700, 0x412: 500, 0x424: 700}
const AFTER_SUMMON := 0x80      # paso propio de 0xa1343d, tras la invocación y antes de la batalla

func _smart() -> bool:
	return (fair & FAIR_SMART) != 0

## El original termina la fase principal al invocar, sin volver a mirar sus magias. Aquí se
## añade un paso después: potenciar o abrir camino al monstruo recién invocado.
func f583cf0() -> int:
	if not _smart() or m.u8(0xa13439) != 2:
		return super()
	if m.u8(0xa1343d) == AFTER_SUMMON:
		if _ai_spells() != 0:
			m.set_u8(0xa13439, 3)
			m.set_u8(0xa1343d, 0)
			m.set_u8(0xa1343a, 0)
	elif f583250() != 0:
		m.set_u8(0xa1343d, AFTER_SUMMON)
		m.set_u8(0xa1343a, 0)
	return 0

## Una magia por llamada; 1 cuando ya no queda ninguna que convenga.
func _ai_spells() -> int:
	var state := m.u8(0xa1343a)
	if state == 200 or state == 201:
		if state == 200:
			_o_prepare_hand_effect()
			m.set_u8(0xa1343a, 201)
		f570040(int(f542f30(0, 0x49c) == 0 and f542f30(1, 0x49c) == 0), 0, 0)
		if (m.u8(0xa13408) & 2) == 0:
			m.set_u8(0xa1343a, 0)
		return 0
	if _ai_jar() and f580370(DRAGON_JAR) != 0:
		return 0
	if _ai_enemy_field() and f580370(DE_SPELL) != 0:
		return 0
	if f571d30(1) == 0:
		return 1   # sin batalla este turno: se guardan
	if _ai_change_of_heart() and f580370(CHANGE_OF_HEART) != 0:
		return 0
	if _ai_stop_defense() >= 0 and f580370(STOP_DEFENSE) != 0:
		return 0
	if rules_game == "kaiba":
		if _ai_snatch_steal() and f580370(SNATCH_STEAL) != 0:
			return 0
		if _ai_block_attack() and f580370(BLOCK_ATTACK) != 0:
			return 0
		if (_ai_shrink() or _ai_grow()) and f580370(MEGAMORPH) != 0:
			return 0
	var equip := _ai_equip()
	if equip > 0 and f580370(equip) != 0:
		return 0
	if rules_game == "kaiba" and _ai_mesmeric() and f580370(MESMERIC_CONTROL) != 0:
		return 0
	return 1

func _ai_monster(p: int, z: int) -> int:
	return m.u32(DuelMem.zone(p, z)) & 0xfff

func _ai_flags(p: int, z: int) -> int:
	return m.u16(DuelMem.zone(p, z) + 6)

## Mayor ATK propio capaz de atacar este turno.
func _ai_best_attack() -> int:
	var best := 0
	for z in 5:
		if f571810(1, z, 0) != 0:
			best = maxi(best, f547c60(1, z))
	return best

## Valor que hay que superar para vencer al monstruo rival, según su posición.
func _ai_wall(z: int) -> int:
	return _seen_def(z) if (_ai_flags(0, z) & 1) != 0 else _seen_atk(z)

func _ai_effect(id: int) -> int:
	var effect := m.local(20)
	m.clear(effect, 20)
	m.set_u16(effect, f401ad0(id))
	m.set_u16(effect + 2, 1)
	return effect

func _ai_has(id: int) -> bool:
	if f57d2c0(1, id) >= 0:
		return true
	for z in range(5, 10):
		if _ai_monster(1, z) == f401ad0(id) and (_ai_flags(1, z) & 2) == 0:
			return true
	return false

## Robar el monstruo que estorba: el más fuerte del rival, si ninguno propio lo vence.
func _ai_change_of_heart() -> bool:
	if not _ai_has(CHANGE_OF_HEART) or f543330(1) == 0:
		return false
	var target := f564f30(_ai_effect(CHANGE_OF_HEART), 0, 1, 1, -1)
	if target < 0 or (_ai_flags(0, target) & 2) == 0:
		return false
	var stolen := f547c60(0, target)
	var own := _ai_best_attack()
	if stolen < 1000 or own > _ai_wall(target):
		return false
	var attack := maxi(own, stolen)
	for z in 5:
		if z != target and _ai_monster(0, z) != 0 and _ai_wall(z) < attack:
			return true
	return f5431b0(0) == 1

## Poner en ataque un monstruo rival que solo resiste por su DEF. Devuelve su zona, o -1.
func _ai_stop_defense() -> int:
	var own := _ai_best_attack()
	var chosen := -1
	var best := 0
	if own == 0 or not _ai_has(STOP_DEFENSE):
		return -1
	var effect := _ai_effect(STOP_DEFENSE)
	for z in 5:
		if _ai_monster(0, z) == 0 or f550390(effect, z << 8) == 0:
			continue
		var damage := own - _seen_atk(z)
		# Si ya se vence su DEF, compensa solo por un daño considerable.
		if damage > (0 if _seen_def(z) >= own else 700) and damage > best:
			best = damage
			chosen = z
	return chosen

## Kaiba. El original solo roba con Snatch Steal desde 1800 de ATK o para tener un tributo.
## Se queda el monstruo: conviene si es bueno o si ninguno propio lo vence.
func _ai_snatch_steal() -> bool:
	if not _ai_has(SNATCH_STEAL) or f543330(1) == 0:
		return false
	var target := f564f30(_ai_effect(SNATCH_STEAL), 0, 1, 1, -1)
	if target < 0 or (_ai_flags(0, target) & 2) == 0:
		return false
	var stolen := f547c60(0, target)
	return stolen >= 1500 or (stolen >= 1000 and _ai_best_attack() <= _ai_wall(target))

## Kaiba. Pasar a defensa un atacante al que no se vence en ataque, si su DEF es menor.
func _ai_block_attack() -> bool:
	var own := _ai_best_attack()
	if own == 0 or not _ai_has(BLOCK_ATTACK):
		return false
	for z in 5:
		if _ai_monster(0, z) != 0 and (_ai_flags(0, z) & 1) == 0 and f547c60(0, z) >= own and f547c80(0, z) < own:
			return true
	return false

## Kaiba. Con más LP que el rival, Megamorph parte por la mitad el ATK del monstruo que la lleva:
## se le pone al más fuerte del rival cuando así cae ante un monstruo propio.
func _ai_shrink() -> bool:
	if m.u16(DuelMem.pl(1)) <= m.u16(DuelMem.pl(0)) or not _ai_has(MEGAMORPH):
		return false
	var target := f57d8b0(_ai_effect(MEGAMORPH), 0, -1)
	if target < 0 or (_ai_flags(0, target) & 1) != 0 or f545620(0, target, MEGAMORPH) != 0:
		return false
	var attack := f547c60(0, target)
	var own := _ai_best_attack()
	return own <= attack and own > attack - f445810(_ai_monster(0, target)) / 2

## Kaiba. Con menos LP dobla el ATK, pero se parte por la mitad en cuanto la CPU se pone por
## delante: solo para vencer a quien no puede, para ganar ya o si aun pegando sigue por detrás.
func _ai_grow() -> bool:
	var lead := m.u16(DuelMem.pl(0)) - m.u16(DuelMem.pl(1))
	if lead <= 0 or not _ai_has(MEGAMORPH):
		return false
	var target := f57d8b0(_ai_effect(MEGAMORPH), 1, -1)
	if target < 0 or f545620(1, target, MEGAMORPH) != 0:
		return false
	var attack := f547c60(1, target)
	var boosted := attack + f445810(_ai_monster(1, target))
	if f5431b0(0) == 0:
		return boosted >= m.u16(DuelMem.pl(0)) or boosted < lead
	for z in 5:
		if _ai_monster(0, z) == 0:
			continue
		if attack <= _ai_wall(z) and _ai_wall(z) < boosted:
			return true
		if (_ai_flags(0, z) & 1) == 0 and boosted - f547c60(0, z) >= m.u16(DuelMem.pl(0)):
			return true
	return false

## Kaiba. El original gasta Megamorph antes de invocar y sin mirar si hace falta.
func f580370(id: int) -> int:
	if id == MEGAMORPH and _smart() and rules_game == "kaiba" and m.u8(0xa1343d) != AFTER_SUMMON:
		return 0
	return super(id)

## Kaiba. Mesmeric Control impide al rival cambiar de posición en su turno. Conviene cuando le
## quedan en ataque más monstruos vencibles de los que se pueden atacar ahora, o cuando guarda en
## defensa uno a la vista que podría pasar a ataque y vencer a los propios.
func _ai_mesmeric() -> bool:
	if not _ai_has(MESMERIC_CONTROL) or (m.u16(DuelMem.pl(0) + 6) & 0x2000) != 0:
		return false
	var own := _ai_best_attack()
	var attackers := 0
	var exposed := 0
	var threat := false
	for z in 5:
		attackers += int(f571810(1, z, 0) != 0)
		if _ai_monster(0, z) == 0:
			continue
		if (_ai_flags(0, z) & 1) == 0:
			exposed += int(f547c60(0, z) < own)
		elif (_ai_flags(0, z) & 2) != 0 and f547c80(0, z) >= own and f547c60(0, z) > own:
			threat = true
	return exposed > attackers or (threat and own > 0)

## Equipo de la mano que deja a un monstruo propio por encima de lo que tiene delante.
func _ai_equip() -> int:
	var totals := {}
	var first := {}
	var ids := range(EQUIP_FIRST, EQUIP_LAST + 1)
	if rules_game == "kaiba":
		ids.append_array(KAIBA_EQUIPS.keys().filter(func(id: int) -> bool: return id > EQUIP_LAST))
	for id: int in ids:
		if id == STOP_DEFENSE or not _ai_has(id) or f5547b0(f401ad0(id)) == 0:
			continue
		var target := f57d8b0(_ai_effect(id), 1, -1)
		if target < 0:
			continue
		var bonus := int(KAIBA_EQUIPS.get(id, EQUIP_BONUS)) if rules_game == "kaiba" else EQUIP_BONUS
		totals[target] = int(totals.get(target, 0)) + bonus * maxi(1, _ai_hand_count(id))
		if not first.has(target):
			first[target] = id
	var strongest := 0
	for z in 5:
		if _ai_monster(0, z) != 0:
			strongest = maxi(strongest, _seen_atk(z))
	var chosen := 0
	var best := 0
	for z in totals:
		var attack := f547c60(1, z)
		var boosted := attack + int(totals[z])
		if boosted > best and boosted > strongest and _ai_equip_helps(attack, boosted):
			best = boosted
			chosen = first[z]
	return chosen

func _ai_equip_helps(attack: int, boosted: int) -> bool:
	if f5431b0(0) == 0 or attack >= 1300 or m.u8(0xa1269a) > 4:
		return true
	for z in 5:
		if _ai_monster(0, z) != 0 and attack <= _ai_wall(z) and _ai_wall(z) < boosted:
			return true
	return false

func _ai_hand_count(id: int) -> int:
	var count := 0
	for hand in m.u8(0xa1269a):
		count += int((m.u16(0xa12d0c + hand * 4) & 0xfff) == f401ad0(id))
	return count

## Solo contra dragones del rival, y si le afecta más que a la CPU.
func _ai_jar() -> bool:
	var balance := 0
	for p in 2:
		for z in 5:
			if _ai_monster(p, z) != 0 and (_ai_flags(p, z) & 2) != 0 and f545c40(p, z) == DRAGON:
				balance += 1 if p == 0 else -1
	return balance > 0 and _ai_has(DRAGON_JAR) and f542f30(0, DRAGON_JAR) + f542f30(1, DRAGON_JAR) == 0

## El original solo mira las zonas normales y no usa De-Spell contra una magia de campo.
## Conviene cuando el campo del rival le favorece a él más que a la CPU.
func _ai_enemy_field() -> bool:
	if _ai_monster(0, 10) == 0 or (_ai_flags(0, 10) & 2) == 0 or not _ai_has(DE_SPELL):
		return false
	var balance := 0
	for p in 2:
		for z in 5:
			var index := _ai_monster(p, z)
			if index != 0 and (_ai_flags(p, z) & 2) != 0:
				balance += (f547c60(p, z) - f445810(index)) * (1 if p == 0 else -1)
	return balance > 0

## FUN_00565800 solo tiene selección humana: la CPU original nunca activa Stop Defense.
func f565800(e: int) -> int:
	if not _smart() or (m.u8(e + 2) & 1) == 0:
		return super(e)
	m.set_u8(e + 10, m.u8(e + 10) & 0xf8)
	var own := _ai_best_attack()
	var chosen := -1
	var best := -99999
	for z in 5:
		if _ai_monster(0, z) != 0 and f550390(e, z << 8) != 0 and own - _seen_atk(z) > best:
			best = own - _seen_atk(z)
			chosen = z
	if chosen >= 0:
		f564ef0(e, 0, chosen)
	return 1

## Batalla a la que responde una trampa: [monstruo rival, monstruo propio], o -1 si no hay.
func _ai_battle(effect: int) -> Array[int]:
	var zones: Array[int] = [-1, -1]
	for side in 2:
		var p := m.u8(effect + 6 + side * 2) & 1
		var z := m.u8(effect + 7 + side * 2)
		if z < 5 and _ai_monster(p, z) != 0:
			zones[p] = z
	return zones

## Trampas que el original coloca pero nunca activa.
func f57f090(effect: int) -> int:
	if not _smart() or effect == 0:
		return super(effect)
	var id := f401a70(m.u16(effect)) & 0xffff
	if id != CASTLE_WALLS and id != REVERSE_TRAP:
		return super(effect)
	if (m.u16(effect + 2) & 0xfc00) != 0x4400:
		return 0
	var zones := _ai_battle(effect)
	if zones[0] < 0 or zones[1] < 0:
		return 0
	var attack := f547c60(0, zones[0])
	var defending := (_ai_flags(1, zones[1]) & 1) != 0
	if (_ai_flags(0, zones[0]) & 1) != 0:
		return 0
	var own := f547c80(1, zones[1]) if defending else f547c60(1, zones[1])
	if own > attack or (defending and own == attack):
		return 0
	if id == CASTLE_WALLS:
		return int(defending and own + 500 >= attack)
	var enemy_index := _ai_monster(0, zones[0])
	var own_index := _ai_monster(1, zones[1])
	var own_base := f445850(own_index) if defending else f445810(own_index)
	return int(own_base * 2 - own > f445810(enemy_index) * 2 - attack)

## FUN_00566ef0: con Castle Walls, la CPU elige el monstruo atacado y no el primero que ve.
func f566ef0(e: int) -> int:
	if _smart() and (m.u8(e + 2) & 1) != 0 and (f401a70(m.u16(e)) & 0xffff) == CASTLE_WALLS:
		var zones := _ai_battle(e)
		m.set_u8(e + 10, m.u8(e + 10) & 0xf8)
		if zones[1] >= 0 and f564ef0(e, 1, zones[1]) != 0:
			return 1
	return super(e)

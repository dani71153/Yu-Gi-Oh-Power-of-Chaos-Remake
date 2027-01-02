extends RefCounted
## El golpe de gracia: si los monstruos de la CPU bastan para acabar el duelo este turno, con qué
## ataques. Solo cuenta lo que se ve; de un monstruo boca abajo supone lo mismo que la IA de siempre.

const CPU := 0xa12698           # bloque del jugador 1


## Los ataques en orden, [[zona, objetivo], ...]; objetivo -1 = directo. Vacío si no llega.
## Con `turning` cuentan también los que están en defensa y aún pueden ponerse en ataque.
static func attacks(d: Duel, turning: bool) -> Array:
	var lp := d.m.u16(DuelMem.pl(0))
	var able := []              # [ATK, zona]
	var total := 0
	for z in 5:
		var zone := DuelMem.zone(1, z)
		var marks := d.m.u8(zone + 6) & 3
		if (d.m.u32(zone) & 0xfff) == 0 or (marks & 2) == 0 or not turning and marks == 3:
			continue
		if marks == 3 and d.f544100(1, z) == 0:
			continue
		able.append([d.f547c60(1, z), z])
		total += able[-1][0]
	if total < lp:
		return []
	if turning and (d.m.u16(0xa133f0) == 0 or (d.m.u8(CPU + 0x10) & 1) != 0 and (d.m.u8(CPU + 8) & 0x40) == 0):
		return []               # este turno no hay batalla
	able = able.filter(func(a: Array) -> bool: return _can_attack(d, a[1]))
	able.sort()

	var line := []              # los que pegan directo aunque haya alguien delante
	var fists := []
	total = 0
	for a: Array in able:
		if d.f571600(1, a[1]) != 0:
			line.append([a[1], -1])
			lp -= a[0]
		else:
			fists.append(a)
			total += a[0]
	if lp <= 0:
		return line
	var walls := []             # [lo que hay que superar, zona, está en ataque]
	for z in 5:
		var zone := DuelMem.zone(0, z)
		if (d.m.u32(zone) & 0xfff) == 0:
			continue
		var standing := (d.m.u8(zone + 6) & 3) == 2
		walls.append([d._seen_atk(z) if standing else d._seen_def(z) + 1, z, standing])
	walls.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var found := []
	if walls.size() <= fists.size() and _clear(walls, fists, 0, total - lp, [], found):
		var used := {}
		for i in walls.size():
			used[found[i]] = true
			line.append([fists[found[i]][1], walls[i][1]])
		for i in fists.size():
			if not used.has(i):
				line.append([fists[i][1], -1])
		return line
	return _trade(walls, fists, lp, line)


## Reparte un atacante por defensor. `spare` es el daño que aún puede perderse por el camino.
static func _clear(walls: Array, fists: Array, i: int, spare: int, taken: Array, found: Array) -> bool:
	if spare < 0:
		return false
	if i == walls.size():
		found.assign(taken)
		return true
	var tried := {}
	for k in fists.size():
		var atk: int = fists[k][0]
		if k in taken or atk < walls[i][0] or tried.has(atk):
			continue
		tried[atk] = true
		if _clear(walls, fists, i + 1, spare - (walls[i][0] if walls[i][2] else atk), taken + [k], found):
			return true
	return false


## Sin despejar la mesa: el daño que entra al vencer a los que están en ataque, los más fuertes contra los más flojos.
static func _trade(walls: Array, fists: Array, lp: int, line: Array) -> Array:
	var open := walls.filter(func(w: Array) -> bool: return w[2])
	for i in mini(open.size(), fists.size()):
		var wall: Array = open[-1 - i]
		var fist: Array = fists[-1 - i]
		if fist[0] <= wall[0]:
			break
		lp -= fist[0] - wall[0]
		line.append([fist[1], wall[1]])
		if lp <= 0:
			return line
	return []


## ¿Podría atacar si estuviera en ataque?
static func _can_attack(d: Duel, z: int) -> bool:
	var at := DuelMem.zone(1, z) + 6
	var marks := d.m.u16(at)
	if (marks & 1) == 0:
		return d.f571810(1, z, 1) != 0
	d.m.set_u16(at, marks & 0xfffe)
	var can := d.f571810(1, z, 1) != 0
	d.m.set_u16(at, marks)
	return can

extends RefCounted
## Cuánto le gusta una mesa a la Estratega: de 0 (perdida) a 1 (ganada).

## Sacados de 760 duelos simulados contra robots con trampas: lo que más predice quién gana son
## los monstruos en pie y las cartas, colocadas o en la mano; el ATK cuenta sobre todo en el mejor.
const WEIGHTS := {"lp": 0.18, "atk": 0.08, "bodies": 0.47, "hand": 0.41, "set": 0.50, "top": 0.39}
const START := 0.51             # con todo igualado: Kaiba acaba de jugar y va por delante


## Lo que se mira, siempre como «lo de Kaiba menos lo tuyo».
static func features(d: Duel) -> Dictionary:
	var out := {"lp": 0.0, "atk": 0.0, "bodies": 0.0, "hand": 0.0, "set": 0.0, "top": 0.0}
	for p in 2:
		var side := 1.0 if p == 1 else -1.0
		var at := DuelMem.pl(p)
		out.lp += side * d.m.u16(at) / 1000.0
		out.hand += side * d.m.u8(at + DuelMem.P_HAND_N)
		var top := 0
		for z in 11:
			var zone := DuelMem.zone(p, z)
			if (d.m.u32(zone) & 0xfff) == 0:
				continue
			if z >= 5:
				out.set += side
				continue
			var atk := d.f547c60(p, z)
			top = maxi(top, atk)
			out.bodies += side
			out.atk += side * maxi(atk, d.f547c80(p, z)) / 1000.0
		out.top += side * top / 1000.0
	return out


static func value(d: Duel) -> float:
	var seen := features(d)
	var sum := START
	for key: String in WEIGHTS:
		sum += WEIGHTS[key] * seen[key]
	return 1.0 / (1.0 + exp(-sum))

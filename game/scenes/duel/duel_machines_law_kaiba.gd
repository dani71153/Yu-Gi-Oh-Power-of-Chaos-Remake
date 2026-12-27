extends RefCounted
## Prensa de sello de Kaiba (Pen de Kaiba, K27): las continuas que prohiben cartas (Imperial Order, Royal
## Decree y Anti-Spell Fragrance). El taller comun es duel_machine_kit_kaiba.gd; quien le da la hora,
## duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El escudo de la ley se alza sobre su carta y un martillo hidraulico lo estampa en cada carta prohibida,
## que queda marcada y apagada hasta que se van las maquinas. De las tapadas no se dice nada: se sellan
## todas. Sin ninguna, solo se alza el escudo.
class Press extends Kit:
	const HIT := 0.70                  # golpe del primer martillo
	const LAG := 0.08                  # y lo que se retrasa cada uno de los demas
	const CROWN := [[-10, 7], [-12, -8], [-5.4, -1.4], [0, -11], [5.4, -1.4], [12, -8], [10, 7]]
	var _presses := []                 # {at, lag, head, body, rods, card, seal, wave, mark, sparks, dust}
	var _leds: ShaderMaterial
	var _source: Array
	var _crest: Array
	var _crest_hub: Node3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D
	var _ends: float


	## Cuando puede seguir el duelo y cuando acaba, con `many` cartas selladas.
	static func free_at(many: int) -> float:
		return HIT + LAG * (many - 1) + 0.62 if many > 0 else 0.85


	static func ends_at(many: int) -> float:
		return HIT + LAG * (many - 1) + 1.30 if many > 0 else 1.25


	## `cards`: {at, roll, texture} de las que se sellan, en el orden en que cae cada martillo.
	func _init(forge: Forge, cards: Array, law: Vector2) -> void:
		super(forge, law, Color(1.0, 0.24, 0.16))
		_ends = ends_at(cards.size())
		_leds = f.lamp_paint(tone, 1.6)
		_source = frame_light(law, tone)
		_crest_hub = f.hub(spot(0, 0, 10))
		_crest = _seal(_crest_hub)
		var middle := Vector2.ZERO
		for i in cards.size():
			var p: Vector2 = cards[i]["at"]
			middle += p / cards.size()
			var hub := f.hub(Forge.place(p.x, p.y, 2.4))
			_presses.append({"at": p, "lag": LAG * i, "card": sick(cards[i]["texture"], p, cards[i]["roll"]),
				"head": f.model(["k27 stamp"], _build_head, Transform3D.IDENTITY, null, [_leds]), "body": f.model(["k27 press"], _build_body, Transform3D.IDENTITY, null, [_leds]),
				"rods": [strut(3.4, chrome()), strut(3.4, chrome())], "seal": _seal(hub), "wave": outline(p, tone, Vector2(36, 47), 2.4), "mark": outline(p, tone, Vector2(35, 46), 1.4),
				"sparks": sparks(190 if cards.size() < 5 else 90, Forge.place(p.x, p.y, 4), {"until": 0.05, "life": 0.55, "reach": 120.0, "spread": 1.4, "wide": 0.5, "tone": Color(1.0, 0.55, 0.25), "power": 1.8}),
				"dust": smoke(40 if cards.size() < 5 else 20, Forge.place(p.x, p.y, 3), {"tone": Color(0.5, 0.42, 0.42), "ring": 34.0, "until": 0.12, "life": 0.7, "climb": 10.0, "drift": 56.0, "size": 30.0, "power": 0.30})})
		if cards.is_empty(): middle = law
		_lamp = f.lamp(Forge.place(middle.x, middle.y + 20, 50), tone, 0.0, 3.0)
		_white = f.lamp(Forge.place(middle.x, middle.y + 130, 150), Color(1.0, 0.95, 0.93), 0.0, 4.6)


	## Sello de luz: dos aros y la corona de la ley.
	func _seal(hub: Node3D) -> Array:
		var out := []
		for mesh: Mesh in [f.frame(Forge.ngon(21, 40), Forge.ngon(19.6, 40), 0, 0.6, 0.05), f.frame(Forge.ngon(16.4, 40), Forge.ngon(15.6, 40), 0, 0.6, 0.05),
				f.prism(_crown(), 0, 0.6, 0.05), f.prism(PackedVector2Array([Vector2(-10, 9), Vector2(10, 9), Vector2(10, 11.6), Vector2(-10, 11.6)]), 0, 0.6, 0.05)]:
			out.append(f.add(mesh, f.ray_paint(tone.lerp(Color(1.0, 0.7, 0.4), 0.35)), Transform3D.IDENTITY, hub, false))
		return out


	func _crown() -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Array in CROWN: out.append(Vector2(p[0], p[1]))
		return out


	## La cara del sello, en Y = 0.
	func _build_head(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(27, 37, 9), 0, 11, 3.5, true), shell(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.octagon(21, 30, 7), 10, 19, 3), steel(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(27.6, 37.6, 9), Forge.octagon(26, 36, 8.6), 4, 6, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(_crown(), 18.6, 20.4, 0.4), f.slot(0), Transform3D.IDENTITY, n, false)
		for x: float in [-20.0, 20.0]:
			for z: float in [-30.0, 30.0]: stud(Vector3(x, 11, z) * S, 2.2, n)


	## La viga con los cilindros, por encima de la carta.
	func _build_body(n: Node3D) -> void:
		put(n, f.box(66, 16, 34, 5), shell(), 0, 0, 0)
		stripes(n, 0, 0, 17.4, 60, 9)
		for x: float in [-17.0, 17.0]:
			f.add(f.tube(8, 8, 24), steel(), Transform3D(Basis.IDENTITY, Vector3(x, 6, 0) * S), n)
			f.add(f.ring(8.4, 1.0, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(x, 17, 0) * S), n, false)
		for x: float in [-33.0, 33.0]: put(n, f.box(8, 22, 24, 3), dark(), x, 0, 0)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, _ends - 0.35, _ends))
		dial_frame(_source, swell(t, 0.0, 0.12, _ends - 0.45, _ends - 0.1))
		var rise := smoothstep(0.04, 0.34, t)
		_crest_hub.transform = Transform3D(toward(0.62 * rise) * Basis.from_scale(Vector3.ONE * lerpf(0.6, 1.7, rise)), spot(0, 0, lerpf(6, 44, rise)))
		for m: MeshInstance3D in _crest: Forge.dial(m, 1.2 * swell(t, 0.06, 0.22, _ends - 0.45, _ends - 0.12))
		var glare := 0.0
		for p: Dictionary in _presses:
			var u: float = t - p["lag"]
			_stamp(p, u)
			glare = maxf(glare, swell(u, HIT - 0.04, HIT + 0.02, HIT + 0.2, HIT + 0.6))
			var still := 1.0 - smoothstep(_ends - 0.40, _ends - 0.12, t)
			for m: MeshInstance3D in p["seal"]: Forge.dial(m, 2.2 * smoothstep(HIT + 0.02, HIT + 0.08, u) * still)
			tune(p["card"], {"dead": still if u > HIT else 0.0, "heat": 0.5 * swell(u, HIT, HIT + 0.02, HIT + 0.2, HIT + 0.55), "dim": f.shade()})
		_lamp.light_energy = 0.10 * rise * (1.0 - smoothstep(_ends - 0.35, _ends, t)) + 0.26 * glare
		_white.light_energy = 0.9 * swell(t, 0.05, 0.3, _ends - 0.5, _ends - 0.1)


	func _stamp(p: Dictionary, u: float) -> void:
		var here: Vector2 = p["at"]
		var up := land(u, 0.02, 0.28, 0.4) * (1.0 - smoothstep(HIT + 0.34, HIT + 0.62, u))
		var fall := pow(clampf((u - HIT + 0.12) / 0.12, 0.0, 1.0), 2.2)
		var roof := lerpf(260, 104, up)
		var y := lerpf(lerpf(roof - 46, 1.6, fall), roof - 46, smoothstep(HIT + 0.20, HIT + 0.46, u))
		p["body"].position = Forge.place(here.x, here.y - 14 * facing, roof)
		p["head"].position = Forge.place(here.x, here.y, y)
		for piece_: Node3D in [p["body"], p["head"], p["rods"][0], p["rods"][1]]: piece_.visible = up > 0.02
		for k in 2: stretch(p["rods"][k], Forge.place(here.x + k * 34 - 17, here.y - 14 * facing, roof), Forge.place(here.x + k * 26 - 13, here.y, y + 16))
		var wide := clampf((u - HIT) / 0.40, 0.0, 1.0)
		p["wave"].transform = Transform3D(Basis.from_scale(Vector3(1 + 0.8 * wide, 1, 1 + 0.8 * wide)), Forge.place(here.x, here.y, 2))
		Forge.dial(p["wave"], 2.4 * (1.0 - wide) if u > HIT else 0.0)
		Forge.dial(p["mark"], 1.6 * swell(u, 0.16, 0.3, HIT - 0.06, HIT))
		tune(p["sparks"], {"t": u - HIT})
		tune(p["dust"], {"t": u - HIT})

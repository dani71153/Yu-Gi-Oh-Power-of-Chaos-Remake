extends RefCounted
## Maquinas con las que atacan algunos monstruos de Kaiba (Pen de Kaiba, K27, 14 a 16): los tres cuellos de
## Blue-Eyes Ultimate Dragon, la cabeza negra de Red-Eyes, los revolveres de Barrel Dragon y el taladro de
## las demas maquinas. El taller comun es duel_machine_kit_kaiba.gd; quien les da la hora,
## duel_attack_machines_kaiba.gd. Se montan como si atacara el jugador de abajo.
##
## HIT es cuando el golpe llega a su sitio: ahi espera la maquina a que el motor diga el resultado.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Arms := preload("res://scenes/duel/duel_monsters_arms_kaiba.gd")
const Bodies := preload("res://scenes/duel/duel_dragon_bodies_kaiba.gd")
const S := Forge.S


## Lo que comparten: de donde sale el golpe, adonde va y como se van.
class Striker extends Kit:
	var quit := 0.0                    # 1 = se ha ido: su monstruo cayo o el ataque se anulo
	var struck := false                # el golpe ya llego: aunque ella se vaya, lo que revento acaba solo
	var held := false                  # lo para el escudo de la defensa
	var _end: Vector3                  # donde llega el golpe
	var _ground: Vector2               # la mesa ahi debajo


	## `goal`: donde golpea, en la mesa; `lift`: a que altura si es en el aire (el escudo o el cristal).
	func _init(forge: Forge, place: Vector2, color: Color, goal: Vector2, lift: float, shield: bool) -> void:
		super(forge, place, color)
		_ground = goal
		_end = Forge.place(goal.x, goal.y, lift)
		held = shield


	func _left() -> float:
		return 1.0 - quit


	## Lo que queda del golpe.
	func _alive() -> float:
		return 1.0 if struck else _left()


	## Marco de luz de la carta que ataca: por ahi sale la maquina.
	func _door(card: Vector2, color: Color, thick := 2.2) -> MeshInstance3D:
		return outline(card, color, Vector2(38, 49), thick)


	static func _aimed(from: Vector3, to: Vector3) -> Basis:
		var z := (to - from).normalized()
		var x := Vector3.UP.cross(z).normalized()
		return Basis(x, z.cross(x), z)


## Un dragon de acero: cabeza y cuello de anillos sobre un cuerpo de duel_dragon_bodies_kaiba.gd.
class Dragon extends Striker:
	const PIECES := 5                  # colmillos de cada lado
	var _body: Bodies.Body


	## `dress`: look, que cuerpo lleva (LauncherSettings.DRAGON_LOOKS), y art, la ilustracion de su carta.
	func _embody(card: Vector2, dress: Dictionary, skin: Dictionary, ends: float, link: Callable) -> void:
		var kind = Bodies.Gate if dress.get("look", "") == "gate" else Bodies.Light
		_body = kind.new(f, card, skin.merged(dress), ends)
		_body.grow_tail(link)


	func _move_body(t: float) -> void:
		_body.now = now
		_body.move(t, _left(), struck and quit > 0.0)


	func close() -> void:
		super()
		_body.close()


	## Mira a +Z, con la nuca en el origen. slot 0, ojos y juntas; slot 1, garganta.
	func _build_head(n: Node3D, plate: Material, bone: Material, jaw: float) -> void:
		var skull := PackedVector2Array([Vector2(-7, -12), Vector2(7, -12), Vector2(10, -3), Vector2(7.5, 9), Vector2(4.4, 27), Vector2(-4.4, 27), Vector2(-7.5, 9), Vector2(-10, -3)])
		var crest := PackedVector2Array([Vector2(-3.4, -14), Vector2(3.4, -14), Vector2(2.4, 14), Vector2(0, 24), Vector2(-2.4, 14)])
		var chin := PackedVector2Array([Vector2(-7, -3), Vector2(7, -3), Vector2(6, 14), Vector2(3.4, 29), Vector2(-3.4, 29), Vector2(-6, 14)])
		var low := Transform3D(Basis(Vector3.RIGHT, jaw), Vector3(0, 0, -5) * S)
		f.add(f.prism(skull, 0, 9, 4.0, true), plate, Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 1, 0) * S), n)
		f.add(f.prism(crest, 0, 5, 2.0, true), bone, Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0, 7.4, 0) * S), n)
		f.add(f.prism(chin, -5, 0, 1.6, true), plate, low, n)
		f.add(ball(4.6, 16), f.slot(1), Transform3D(Basis.IDENTITY, Vector3(0, -1.5, 7) * S), n, false)
		for s: float in [-1.0, 1.0]:
			var cheek := PackedVector2Array([Vector2(0, -9), Vector2(s * 9, -16), Vector2(s * 5, 2), Vector2(0, 5)])
			put(n, f.box(1.4, 2.4, 6, 0.5), f.slot(0), s * 7.8, 6.6, 6, Basis(Vector3.UP, -s * 0.16), false)
			f.add(f.tube(3.2, 0.2, 30, 10), bone, Transform3D(Basis(Vector3(1, 0, s * 0.42).normalized(), -1.25), Vector3(s * 9, 11, -21) * S), n)
			f.add(f.tube(2.2, 0.2, 17, 10), bone, Transform3D(Basis(Vector3(1, 0, s).normalized(), -1.35), Vector3(s * 14, 4, -13) * S), n)
			f.add(f.prism(cheek, 0, 2.4, 0.8, true), plate, Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * 7, 3, 0) * S), n)
			for k in PIECES:
				var u := k / float(PIECES - 1)
				f.add(f.tube(0.1, 1.1, 5, 6), chrome(), Transform3D(Basis.IDENTITY, Vector3(s * lerpf(6.0, 3.4, u), -0.6, 10 + k * 4.0) * S), n)
				f.add(f.tube(1.0, 0.1, 4.4, 6), chrome(), low * Transform3D(Basis.IDENTITY, Vector3(s * lerpf(5.2, 2.8, u), 1.8, 13 + k * 4.0) * S), n)


	## Anillo de cuello, con el eje en Y.
	func _build_ring(n: Node3D, plate: Material, bone: Material) -> void:
		f.add(f.tube(9.0, 7.6, 9, 14), plate, Transform3D.IDENTITY, n)
		f.add(f.tube(7.0, 7.0, 13, 14), dark(), Transform3D.IDENTITY, n)
		f.add(f.ring(7.6, 0.6, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 5.4, 0) * S), n, false)
		f.add(f.prism(PackedVector2Array([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(0, 11)]), -3, 3, 0.8, true), bone, Transform3D(Basis.IDENTITY, Vector3(0, 0, 7) * S), n)


	## Anillos por la curva de `a` a `d`, con dos tiradores; `shown`: el tramo que ha salido. Devuelve
	## donde acaba, que es donde va la cabeza: al guardarse vuelve por su cuello. `thick`: grueso en la base.
	func _pose_neck(rings: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, shown: float, thick := 1.25) -> Vector3:
		for i in rings.size():
			var u := (i + 0.5) / rings.size() * maxf(shown, 0.01)
			var p := a.bezier_interpolate(b, c, d, u)
			var q := a.bezier_interpolate(b, c, d, minf(u + 0.02, 1.0))
			rings[i].transform = Forge.span(p, q if q != p else p + Vector3.UP * 0.01)
			rings[i].position = p
			rings[i].scale = Vector3.ONE * lerpf(thick, 0.95, u)
			rings[i].visible = shown > 0.03
		return a.bezier_interpolate(b, c, d, clampf(shown, 0.0, 1.05))


## Blue-Eyes Ultimate Dragon: sus tres cabezas de acero blanco cargan a la vez y los tres rayos se
## juntan en uno.
class Hydra extends Dragon:
	const HIT := 0.80
	const ENDS := 2.0
	const BREAKS := 0.0                # del golpe a que se rompe la carta
	const RINGS := 9
	var _rings := []
	var _heads := []
	var _halos := []
	var _beams := []
	var _bolts := []
	var _main := []
	var _throat: ShaderMaterial
	var _core: MeshInstance3D
	var _boom: MeshInstance3D
	var _wave: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _blue: OmniLight3D
	var _white: OmniLight3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card + Vector2(0, 20), Color(0.45, 0.80, 1.0), goal, lift, shield)
		var leds := f.lamp_paint(Color(0.35, 0.75, 1.0), 1.8)
		_throat = f.lamp_paint(Color(0.8, 0.95, 1.0), 0.4)
		var white := f.metal(Color(0.88, 0.93, 1.0), 0.22, 0.35, 0.45)
		var blue := f.metal(Color(0.32, 0.50, 0.78), 0.25, 0.3, 0.8)
		var link := func() -> Node3D: return f.model(["k27 neck w"], _build_ring.bind(white, blue), Transform3D.IDENTITY, null, [leds, _throat])
		_embody(card, dress, {"key": "w", "necks": [-1.0, 0.0, 1.0], "plate": [Color(0.86, 0.91, 1.0), 0.23, 0.35, 0.45], "bone": [Color(0.31, 0.49, 0.78), 0.25, 0.3, 0.8],
			"leds": Color(0.35, 0.75, 1.0), "glow": 1.6, "beam": tone}, ENDS, link)
		for i in 3:
			_rings.append(range(RINGS).map(func(_k: int) -> Node3D: return link.call()))
			_heads.append(f.model(["k27 dragon w"], _build_head.bind(white, blue, 0.42), Transform3D.IDENTITY, null, [leds, _throat]))
			_halos.append(f.halo(Vector3.ZERO, 74, tone, 0.0))
			_beams.append([laser(3.2, tone), laser(1.3, Color.WHITE)])
		for thick: float in [12.0, 6.5, 2.8]: _main.append(laser(thick, tone if thick > 5.0 else Color.WHITE))
		for i in 6: _bolts.append(bolt(Vector3.ZERO, Vector3.UP, 7.0, 2.6, Color(0.75, 0.92, 1.0)))
		_core = f.add(ball(12), f.lamp_paint(Color(0.55, 0.82, 1.0), 1.1), Transform3D.IDENTITY, null, false)
		_boom = f.halo(_end + Vector3(0, 16, 0) * S, 210, tone, 0.0)
		_spark = sparks(300, _end + Vector3(0, 8, 0) * S, {"until": 0.4, "life": 0.55, "reach": 130.0, "spread": 1.2, "tone": Color(0.7, 0.9, 1.0), "power": 1.8})
		_smoke = smoke(50, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.45, 0.6, 0.8), "ring": 30.0, "until": 0.4, "life": 0.9, "climb": 40.0, "drift": 50.0, "size": 40.0, "power": 0.25})
		_wave = f.add(f.ring(30, 1.4), f.ray_paint(tone), Transform3D.IDENTITY, null, false)
		_lamp = f.lamp(_end + Vector3(0, 40, 0) * S, tone, 0.0, 2.8)
		_blue = f.lamp(spot(0, 0, 110), tone, 0.0, 2.4)
		_white = f.lamp(spot(-40, 120 * facing, 210), Color(0.95, 0.97, 1.0), 0.0, 5.0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.72, ENDS) * _alive())
		_move_body(t)
		var up := _body.up
		var load := smoothstep(0.46, 0.76, t) * left
		var fire := swell(t, 0.76, 0.80, 1.16, 1.36) * left
		var meet := spot().lerp(_end, 0.56)
		meet.y = 66 * S
		for i in 3: _pose_one(i, i - 1.0, t, up, load, fire, meet)
		for k in 3:
			stretch(_main[k], meet, _end + Vector3(0, 6 if _end.y <= 0.0 else 0, 0) * S)
			Forge.dial(_main[k], [0.20, 0.40, 1.4][k] * fire)
		var swollen := load * (1.0 - smoothstep(1.16, 1.36, t)) * (0.75 + 0.35 * fire)
		_core.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(swollen, 0.01)), meet)
		_core.visible = swollen > 0.02
		Forge.dial(_boom, 0.24 * fire)
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.04})
		var gone := clampf((t - HIT) / 0.4, 0.0, 1.0)
		_wave.transform = Transform3D(Basis.from_scale(Vector3(0.6 + 1.5 * gone, 1, 0.6 + 1.5 * gone)), Forge.place(_ground.x, _ground.y, 4))
		Forge.dial(_wave, 2.2 * (1.0 - gone) * _alive() if t > HIT and _end.y <= 0.0 else 0.0)
		_throat.set_shader_parameter("power", 0.4 + 2.2 * load)
		_lamp.light_energy = 0.20 * fire
		_blue.light_energy = 0.06 * up
		_white.light_energy = 0.62 * up


	## Un cuello; `side` -1, 0 o 1. Abre la boca hacia `meet`, donde se juntan los tres rayos.
	func _pose_one(i: int, side: float, t: float, up: float, load: float, fire: float, meet: Vector3) -> void:
		var middle := 1.0 - absf(side)
		var foot: Vector3 = _body.base * (_body.socket(side) * S)
		var way := (_body.base.basis * _body.lean(side)).normalized()
		var head := spot(side * 60 + 3 * sin(t * 3.0 + i), -26 - 22 * middle, lerpf(20, 88 + 24 * middle, up))
		head = _pose_neck(_rings[i], foot, foot + way * 46 * S, head + Vector3(side * 16, -8, 34) * S, head, up)
		_heads[i].transform = Transform3D(_aimed(head, meet).scaled_local(Vector3.ONE * lerpf(0.5, 1.3, up)), head)
		_heads[i].visible = up > 0.1
		var mouth := head + (meet - head).normalized() * 34 * S
		_halos[i].position = mouth
		Forge.dial(_halos[i], (0.26 * load + 0.08 * fire) * up)
		for k in 2:
			stretch(_beams[i][k], mouth, meet)
			Forge.dial(_beams[i][k], [0.6, 1.8][k] * fire)
			var goal := meet if k == 0 else mouth + Vector3(cos(t * 40 + i) * 16, sin(t * 33 + i) * 16, 6) * S
			tune(_bolts[i * 2 + k], {"a": mouth / S, "b": goal / S, "t": t, "power": 1.4 * swell(t, 0.5, 0.6, 0.8, 0.95) * _left()})


## Red-Eyes B. Dragon: el dragon negro sale entre humo, traga aire y escupe una bola de fuego.
class Ember extends Dragon:
	const HIT := 0.95
	const ENDS := 2.1
	const BREAKS := 0.0
	const RINGS := 13
	const SPITS := 0.74                # sale la bola
	const SHOTS := 5
	const FLAMES := 9
	var _rings: Array
	var _head: Node3D
	var _bend := 1.0                   # el cuello se arquea hacia el lado contrario al golpe
	var _throat: ShaderMaterial
	var _shot := []
	var _boom := []
	var _halo: MeshInstance3D
	var _flash: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _fume: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card + Vector2(0, 24), Color(1.0, 0.36, 0.06), goal, lift, shield)
		if goal.x > card.x + 1.0: _bend = -1.0
		var leds := f.lamp_paint(Color(1.0, 0.10, 0.05), 0.75)
		_throat = f.lamp_paint(Color(1.0, 0.55, 0.15), 0.3)
		# Vista de frente (la del rival), una chapa tan pulida refleja el foco como una mancha blanca.
		var dull := facing < 0.0
		var plate := f.metal(Color(0.15, 0.16, 0.21), 0.5 if dull else 0.38, 0.3, 0.6)
		var bone := f.metal(Color(0.55, 0.12, 0.10), 0.5 if dull else 0.35, 0.3, 0.5)
		var link := func() -> Node3D: return f.model(["k27 neck b", dull], _build_ring.bind(plate, bone), Transform3D.IDENTITY, null, [leds, _throat])
		_embody(card, dress, {"key": "b", "necks": [0.0], "plate": [Color(0.15, 0.16, 0.21), 0.5 if dull else 0.38, 0.3, 0.6], "bone": [Color(0.55, 0.12, 0.10), 0.5 if dull else 0.35, 0.3, 0.5],
			"leds": Color(1.0, 0.12, 0.05), "glow": 0.9, "beam": Color(1.0, 0.30, 0.10)}, ENDS, link)
		_rings = range(RINGS).map(func(_k: int) -> Node3D: return link.call())
		_head = f.model(["k27 dragon b", dull], _build_head.bind(plate, bone, 0.55), Transform3D.IDENTITY, null, [leds, _throat])
		for i in SHOTS: _shot.append(fireball(10, i * 2.3))
		for i in FLAMES: _boom.append(fireball(10, 20 + i * 1.7))
		_halo = f.halo(Vector3.ZERO, 120, tone, 0.0)
		_flash = f.halo(_end + Vector3(0, 20, 0) * S, 230, tone, 0.0)
		_spark = sparks(300, _end + Vector3(0, 6, 0) * S, {"until": 0.2, "life": 0.8, "reach": 150.0, "fall": 60.0, "spread": 1.2, "wide": 0.6, "tone": Color(1.0, 0.5, 0.15), "power": 2.2})
		_smoke = smoke(60, _end + Vector3(0, 8, 0) * S, {"tone": Color(0.22, 0.17, 0.16), "ring": 26.0, "until": 0.3, "life": 0.8, "climb": 80.0, "drift": 30.0, "size": 46.0, "power": 0.32})
		_fume = smoke(50, Forge.place(card.x, card.y, 6), {"tone": Color(0.30, 0.10, 0.08), "loops": true, "until": 99.0, "ring": 34.0, "life": 1.0, "climb": 40.0, "drift": 14.0, "size": 34.0, "power": 0.0})
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 3.0)
		_white = f.lamp(spot(-60, 130 * facing, 190), Color(0.95, 0.95, 1.0), 0.0, 5.0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.82, ENDS) * _alive())
		_move_body(t)
		var up := _body.up
		var load := smoothstep(0.40, 0.68, t) * (1.0 - smoothstep(0.72, 0.80, t)) * left
		var kick := swell(t, 0.70, SPITS, 0.80, 1.0) * left
		var foot: Vector3 = _body.base * (_body.socket(0.0) * S)
		var way := (_body.base.basis * _body.lean(0.0)).normalized()
		var head := spot(-20 * _bend, -42 + 12 * kick - 6 * load, lerpf(20, 104, up) + 6 * load)
		var goal := _end + Vector3(0, 10 if _end.y <= 0.0 else 0, 0) * S
		head = _pose_neck(_rings, foot, foot + (way * 66 + Vector3(14 * _bend, 0, 0)) * S, head + Vector3(44 * _bend, 10, 46) * S, head, up, 1.6)
		_head.transform = Transform3D((_aimed(head, goal) * Basis(Vector3.RIGHT, -0.35 * load)).scaled_local(Vector3.ONE * lerpf(0.5, 1.75, up)), head)
		_head.visible = up > 0.1
		var mouth := head + (goal - head).normalized() * 52 * S
		var go := clampf((t - SPITS) / (HIT - SPITS), 0.0, 1.0)
		var flies := go > 0.0 and t <= HIT   # si el resultado tarda, espera ya encima
		for i in SHOTS:
			var u := clampf(go - i * 0.09, 0.0, 1.0)
			_shot[i].visible = left > 0.5 and ((load > 0.05 and i == 0 and go <= 0.0) or (flies and u > 0.0))
			_shot[i].position = mouth.lerp(goal, u)
			_shot[i].scale = Vector3.ONE * ((6 + 16 * load) if go <= 0.0 else (27.0 - 4.0 * i))
			tune(_shot[i], {"age": 0.12 + 0.13 * i + 0.1 * go})
		_burst(t, _alive())
		_halo.position = mouth if go <= 0.0 else mouth.lerp(goal, go)
		Forge.dial(_halo, 0.45 * maxf(load, left if flies else 0.0))
		Forge.dial(_flash, 0.5 * swell(t, HIT - 0.01, HIT + 0.03, 1.05, 1.4) * _alive())
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.05})
		tune(_fume, {"t": t, "power": 0.22 * up})
		_throat.set_shader_parameter("power", 0.3 + 2.8 * maxf(load, kick))
		_lamp.position = _halo.position + Vector3(0, 0.3, 0)
		_lamp.light_energy = 0.14 * load + 0.26 * swell(t, SPITS, 0.8, 1.1, 1.6) * _alive()
		_white.light_energy = (1.3 if facing > 0.0 else 0.7) * up


	## Llamas que se abren desde el golpe y se vuelven humo; la primera es la propia bola, que revienta.
	## Contra el escudo, mas pequeñas.
	func _burst(t: float, alive: float) -> void:
		var size := 0.6 if held else 1.0
		for i in FLAMES:
			var age := clampf((t - HIT - 0.02 * i) / 0.75, 0.0, 1.0)
			var a := i * 2.4
			var out := (0.4 + age) * size if i > 0 else 0.0
			var ends := 1.0 - smoothstep(0.55, 1.0, age)   # se consumen: sin manchas negras
			_boom[i].visible = age > 0.0 and age < 1.0 and alive > 0.02
			_boom[i].position = _end + Vector3(cos(a) * 40 * out, 12 + 60 * age * (0.5 + 0.12 * (i % 5)), sin(a) * 46 * out) * S
			_boom[i].scale = Vector3.ONE * ((8 if i > 0 else 25) + 21 * sqrt(age)) * size * maxf(alive * ends, 0.01)
			tune(_boom[i], {"age": 0.1 + 0.6 * age})


## Barrel Dragon: los tres revolveres con los que tira sus monedas suben sobre la carta, hacen girar el
## tambor, apuntan y disparan a la vez.
class Guns extends Striker:
	const HIT := 0.78
	const ENDS := 1.9
	const BREAKS := 0.04
	var _arms: Arms.Revolver
	var _white: OmniLight3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false) -> void:
		super(forge, card, Color(1.0, 0.30, 0.14), goal, lift, shield)
		_arms = Arms.Revolver.new(f, card, goal)
		_arms._spark.position = _end + Vector3(0, 2, 0) * S
		tune(_arms._spark, {"level": _end.y / S + 2.0})
		Forge.dial(_arms._mark, 0.0)
		_arms.turn = atan2(card.x - goal.x, card.y - goal.y) * 0.85
		_white = f.lamp(spot(-50, 110 * facing, 200), Color(0.97, 0.97, 1.0), 0.0, 5.0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		var up := land(t, 0.03, 0.36, 0.5) * (1.0 - smoothstep(1.42, 1.74, t)) * left
		_arms._mount.position = spot(0, 0, lerpf(-34, 0, up))
		_arms._mount.visible = up > 0.01
		var fire := t - HIT
		var target := _end + Vector3(0, 4 if _end.y <= 0.0 else 0, 0) * S
		for i in 3:
			_arms.place_gun(i, up, fire if left > 0.5 else -1.0, (t - 0.26 - i * 0.07) / 0.30, 0.9 * swell(t, 0.36, 0.46, HIT - 0.04, HIT) * left, target, 0.12)
			var ready := smoothstep(0.50 + i * 0.07, 0.54 + i * 0.07, t)
			_arms._lights[i].set_shader_parameter("tone", Color(1.0, 0.62, 0.2).lerp(RED, ready))
			_arms._lights[i].set_shader_parameter("power", lerpf(0.4 + 0.3 * sin(t * 40), 0.75, ready))
		# Las llamas encogen antes de ponerse negras.
		var size := (0.65 if held or _end.y > 0.0 else 1.0) * (1.0 - smoothstep(0.22, 0.46, fire))
		_arms.blast(fire if _alive() > 0.02 else -1.0, target, maxf(size, 0.01))
		_arms._leds.set_shader_parameter("power", 1.2)
		_arms._lamp.light_energy = 0.12 * up + (0.6 * exp(-fire * 5.0) if fire > 0.0 else 0.0) * left
		_white.light_energy = 0.8 * up


## Taladro de los demas monstruos maquina: un carro con orugas embiste y perfora la carta del rival.
class Drill extends Striker:
	const HIT := 0.70
	const ENDS := 1.9
	const BREAKS := 0.30               # la perfora antes de romperla
	const REACH := 88.0                # del centro del carro a la punta
	const RUN := 30.0                  # lo que corre como poco antes de tocar
	const SIZE := 1.12
	var _cart: Node3D
	var _bit: Node3D
	var _hole: MeshInstance3D
	var _halo: MeshInstance3D
	var _gate: MeshInstance3D
	var _tracks := []
	var _spark: MultiMeshInstance3D
	var _chips: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D
	var _way: Vector2
	var _from: Vector2                 # donde asoma el carro
	var _stop: Vector2                 # y donde esta cuando la punta toca


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false) -> void:
		super(forge, card, Color(1.0, 0.70, 0.15), goal, lift, shield)
		_way = (goal - card).normalized()
		_stop = goal - _way * (REACH + (4.0 if held else 20.0))
		var far := maxf((_stop - card).dot(_way), 0.0)
		_from = _stop - _way * maxf(far, RUN)
		var leds := f.lamp_paint(tone, 1.7)
		_cart = f.model(["k27 drill cart"], _build_cart, Transform3D.IDENTITY, null, [leds])
		_bit = f.model(["k27 drill"], _build_bit, Transform3D.IDENTITY, _cart, [leds])
		_hole = f.add(f.tube(16, 16, 0.6, 30), f.metal(Color(0.02, 0.02, 0.03), 0.9, 0.2, 0.1), Transform3D.IDENTITY, null, false)
		_spark = sparks(300, Vector3.ZERO, {"loops": true, "until": 99.0, "life": 0.4, "reach": 110.0, "fall": 60.0, "spread": 1.0, "way": Vector3(-_way.x, 0.7, -_way.y), "power": 0.0})
		_chips = sparks(120, _end + Vector3(0, 6, 0) * S, {"loops": true, "until": 99.0, "life": 0.6, "reach": 80.0, "fall": 120.0, "spread": 1.2, "wide": 1.3, "tone": Color(0.75, 0.6, 0.4), "power": 0.0})
		_smoke = smoke(40, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.4, 0.38, 0.36), "loops": true, "until": 99.0, "ring": 18.0, "life": 0.7, "climb": 40.0, "drift": 34.0, "size": 30.0, "power": 0.0})
		_dust = smoke(30, Vector3.ZERO, {"tone": Color(0.42, 0.42, 0.48), "loops": true, "until": 99.0, "ring": 16.0, "life": 0.5, "climb": 10.0, "drift": 26.0, "size": 24.0, "power": 0.0})
		_halo = f.halo(Vector3.ZERO, 90, Color(1.0, 0.6, 0.25), 0.0)
		_gate = _door(card, tone, 1.8)
		for i in 2: _tracks.append(laser(1.6, Color(1.0, 0.6, 0.2)))
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 2.0)
		_white = f.lamp(spot(-43, 78 * facing, 190), Color(0.97, 0.97, 1.0), 0.0, 5.0)


	## Avanza hacia +Z.
	func _build_cart(n: Node3D) -> void:
		put(n, f.box(40, 18, 50, 7), shell(), 0, 20, -6)
		put(n, f.box(28, 11, 30, 5), steel(), 0, 33, -10)
		put(n, f.box(18, 7, 14, 3), dark(), 0, 41, -14)
		put(n, f.box(22, 3, 2, 0.6), f.slot(0), 0, 34, 6, Basis.IDENTITY, false)
		f.rod(Vector3(0, 21, 14) * S, Vector3(0, 21, 30) * S, 12.0, dark(), n)
		f.rod(Vector3(0, 21, 20) * S, Vector3(0, 21, 25) * S, 15.0, steel(), n)
		f.rod(Vector3(0, 21, 26) * S, Vector3(0, 21, 28) * S, 13.4, f.slot(0), n)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(13, 20, 64, 6), dark(), s * 26, 11, -6)
			put(n, f.box(15, 5, 56, 2), shell(), s * 26, 21, -6)
			put(n, f.box(1.2, 2, 50, 0.3), f.slot(0), s * 34, 20, -6, Basis.IDENTITY, false)
			for k in 12: put(n, f.box(14.4, 3, 3, 0.6), steel(), s * 26, 1.2, -34 + k * 5.2)
			for k in 4: f.rod(Vector3(s * 32, 10, -26 + k * 13.4) * S, Vector3(s * 34.4, 10, -26 + k * 13.4) * S, 5.4, chrome(), n)
			f.rod(Vector3(s * 11, 34, -26) * S, Vector3(s * 11, 52, -34) * S, 3.0, chrome(), n)


	## Cono hacia +Z con tres filos en espiral; la base, en el origen.
	func _build_bit(n: Node3D) -> void:
		var lying := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.tube(15.5, 0.4, 50, 32), f.metal(Color(0.80, 0.84, 0.92), 0.2, 0.3, 0.9), Transform3D(lying, Vector3(0, 0, 25) * S), n)
		for k in 3:
			var edge := []
			for i in 46:
				var u := i / 45.0
				var r := 16.4 * (1.0 - u) + 0.8
				var a := u * TAU * 2.6 + k * TAU / 3
				edge.append(Vector3(cos(a) * r, sin(a) * r, u * 48.0) * S)
			f.add(Forge.hose(edge, 1.9, 8), f.metal(Color(1.0, 0.72, 0.22), 0.24, 0.3, 0.9), Transform3D.IDENTITY, n)
		f.add(f.tube(17, 17, 5, 24), steel(), Transform3D(lying, Vector3(0, 0, -2) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.18, 1.55, ENDS) * _alive())
		var up := land(t, 0.04, 0.32, 0.6) * (1.0 - smoothstep(1.42, 1.72, t)) * left
		var go := smoothstep(0.44, HIT, t)
		var push := 0.0 if held else smoothstep(HIT, 1.06, t)
		var on := swell(t, HIT, 0.74, 1.06, 1.24) * left
		# Contra el escudo rebota; si perfora, tiembla.
		var back := swell(t, 1.0, 1.12, 1.2, 1.4) * 14.0 if held else 0.0
		var here := (_from.lerp(_stop, go) + _way * (24.0 * push - back)).lerp(_from, smoothstep(1.26, 1.66, t))
		var pitch := -0.10 * swell(t, 0.42, 0.5, 0.56, HIT)
		_cart.transform = Transform3D(Basis(Vector3.UP, atan2(_way.x, _way.y)) * Basis(Vector3.RIGHT, pitch) * Basis.from_scale(Vector3.ONE * maxf(up, 0.01) * SIZE),
			Forge.place(here.x + 1.2 * sin(now * 90) * on, here.y, lerpf(2, 4, up)))
		_cart.visible = up > 0.02
		_bit.transform = Transform3D(Basis(Vector3.BACK, now * 34.0), Vector3(0, 21, 30) * S)
		var tip: Vector3 = _cart.transform * (Vector3(0, 21, 78) * S)
		_spark.position = tip
		tune(_spark, {"t": now, "level": maxf(tip.y / S, 0.0), "power": 2.4 * on})
		tune(_chips, {"t": now, "power": 0.0 if held else 1.2 * on})
		tune(_smoke, {"t": now, "power": 0.22 * on})
		_halo.position = tip
		Forge.dial(_halo, 0.55 * on)
		_dust.position = Forge.place(here.x - _way.x * 30, here.y - _way.y * 30, 3)
		tune(_dust, {"t": now, "power": 0.24 * swell(t, 0.42, 0.5, 0.75, 0.9) * left})
		# El agujero va en la carta: se cierra cuando ella se deshace.
		var bored := push * (1.0 - smoothstep(HIT + BREAKS, HIT + BREAKS + 0.25, t)) * left
		_hole.position = Forge.place(_ground.x, _ground.y, 1.2)
		_hole.visible = bored > 0.05
		_hole.scale = Vector3(maxf(bored, 0.01), 1, maxf(bored, 0.01))
		for i in 2:
			var side := _way.orthogonal() * (i * 2 - 1) * 29.0
			stretch(_tracks[i], Forge.place(_from.x + side.x, _from.y + side.y, 1.4), Forge.place(here.x + side.x, here.y + side.y, 1.4))
			Forge.dial(_tracks[i], 0.9 * swell(t, 0.46, 0.6, 0.9, 1.3) * left)
		Forge.dial(_gate, 1.6 * swell(t, 0.02, 0.14, 0.5, 0.8) * left)
		_lamp.position = tip + Vector3(0, 0.3, 0.1)
		_lamp.light_energy = 0.34 * on
		_white.light_energy = 0.8 * up

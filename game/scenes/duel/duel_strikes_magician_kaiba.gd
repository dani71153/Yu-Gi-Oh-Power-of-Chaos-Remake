extends RefCounted
## Dark Magician en Kaiba (Pen K33, punto 14): el baculo y, con la carta potenciada, el mago en persona. En los dos la
## esfera negra va en linea recta y el no se mueve de su carta.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El baculo sale de la carta, traza un circulo y apunta; la esfera negra crece en la punta, sale recta
## y se vuelve un agujero negro que se traga la carta.
class Wand extends Body.Figure:
	const HIT := 0.86
	const ENDS := 1.95
	const BREAKS := 0.0
	const FIRES := 0.75
	const BIG := 10.5
	var _staff: Node3D
	var _leds: ShaderMaterial
	var _gem: ShaderMaterial
	var _seal: MeshInstance3D
	var _aim: MeshInstance3D
	var _arc: MeshInstance3D
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _drink: MultiMeshInstance3D
	var _feed: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _bolts := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.56, 0.16, 1.0)))
		_leds = f.lamp_paint(Color(1.0, 0.12, 0.2), 1.0)
		_gem = f.lamp_paint(Color(0.85, 1.0, 0.92), 0.9)
		_staff = f.model(["k33 staff"], _build_staff, Transform3D.IDENTITY, null, [_leds, _gem])
		_conjure()
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(126, 126) * S
		_seal = f.add(mesh, f.paint(Base.SEAL, {"tone": tone}), Transform3D(Basis.IDENTITY, spot(0, 0, 2.2)), null, false)
		var small := PlaneMesh.new()
		small.size = Vector2(66, 66) * S
		_aim = f.add(small, f.paint(Base.SEAL, {"tone": tone.lerp(Color.WHITE, 0.15)}), Transform3D.IDENTITY, null, false)
		_arc = _fan(func(u: float) -> Array:
			var g := (u - 1.0) * 2.6
			return [Vector3.ZERO, Vector3(sin(g), 0, cos(g))], 30, 62, tone)
		_drink = cubes(GATHER, 90, shades(tone), {"on": 0.0}, spot(0, 0, 40))
		_feed = cubes(GATHER, 90, shades(tone), {"on": 0.0}, _end + Vector3(0, 24, 0) * S)
		_spark = sparks(170, _end + Vector3(0, 18, 0) * S, {"until": 0.06, "life": 0.6, "reach": 130.0, "spread": 1.2, "tone": tone, "power": 1.0})
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 20, 0) * S, 180, tone, 0.0)
		for i in 5: _bolts.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 1.5, tone.lerp(Color.WHITE, 0.35)))


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.24, 0.4) * left
		var gone := smoothstep(1.20, 1.48, t)
		# Molinete que frena apuntando al rival.
		var twirl := 7.6 * pow(1.0 - smoothstep(0.06, 0.52, t), 1.6)
		var aimed := smoothstep(0.34, 0.54, t)
		var kick := swell(t, FIRES, FIRES + 0.03, FIRES + 0.05, FIRES + 0.26)
		var size := 0.84 * maxf(up * (1.0 - gone), 0.01)
		var pitch := lerpf(0.10, -0.16, aimed) - 0.22 * kick + 0.015 * sin(now * 5.0)
		var turn := _ahead() * Basis(Vector3.UP, twirl) * Basis(Vector3.RIGHT, pitch)
		var hub_ := spot(0, 0, lerpf(6, 40, up) - 30.0 * gone) + _way3() * (lerpf(0.0, -4.0, aimed) - 15.0 * kick) * S
		_staff.transform = Transform3D(turn.scaled_local(Vector3.ONE * size), hub_)
		_staff.visible = size > 0.03
		_arc.transform = Transform3D(_ahead() * Basis(Vector3.UP, twirl), hub_)
		tune(_arc, {"power": 1.0 * swell(t, 0.10, 0.18, 0.36, 0.50) * left})
		_gem.set_shader_parameter("power", 1.0)
		_leds.set_shader_parameter("power", 0.6 + 1.2 * smoothstep(0.4, 0.7, t))
		# La esfera: en la punta, en vuelo recto y sobre la carta.
		var tip := hub_ + turn * Vector3(0, 0, 103) * 0.84 * S
		var fly := clampf((t - FIRES) / (HIT - FIRES), 0.0, 1.0)
		var rest := _end + Vector3(0, 24, 0) * S
		var grow := land(t, 0.44, 0.70, 0.6) * left
		var shut := smoothstep(1.10, 1.19, t)
		var place := tip.lerp(rest, fly * fly * (3.0 - 2.0 * fly) if fly > 0.0 else 0.0)
		if fly > 0.0: place = _launch(tip).lerp(rest, pow(fly, 1.25))
		var radius := BIG * grow * (1.0 + 0.05 * sin(now * 23.0)) * lerpf(1.0, 1.18, smoothstep(HIT, HIT + 0.12, t)) * (1.0 - shut)
		var open := smoothstep(HIT - 0.02, HIT + 0.12, t)
		_hold_orb(place, radius, lerpf(2.3, 4.6, open), grow * (1.0 - smoothstep(1.08, 1.2, t)) * lerpf(0.75, 1.0, open) * _alive(), toward(0.16))
		for k in 2:
			stretch(_tail[k], _launch(tip) if fly > 0.0 else tip, place)
			Forge.dial(_tail[k], [0.35, 0.9][k] * swell(t, FIRES, FIRES + 0.03, HIT, HIT + 0.14) * left)
		tune(_seal, {"t": now, "open": lerpf(0.25, 1.0, land(t, 0.10, 0.34, 0.2)), "power": 0.85 * swell(t, 0.10, 0.28, 0.92, 1.24) * left})
		_aim.transform = Transform3D(_ahead() * Basis(Vector3.RIGHT, PI / 2 - 0.85), tip + turn * Vector3(0, 0, -6) * S)
		tune(_aim, {"t": -now * 1.6, "open": lerpf(0.2, 1.0, land(t, 0.42, 0.60, 0.2)) + 0.5 * smoothstep(FIRES, FIRES + 0.2, t), "power": 0.9 * swell(t, 0.42, 0.56, FIRES, FIRES + 0.18) * left})
		_drink.position = place
		tune(_drink, {"t": now, "on": 1.2 * swell(t, 0.44, 0.54, 0.68, FIRES) * left})
		tune(_feed, {"t": now, "on": 1.3 * swell(t, HIT, HIT + 0.05, 1.04, 1.12) * _alive()})
		if _prey != null:
			var lift := smoothstep(HIT, HIT + 0.10, t)
			var eat := clampf((t - HIT - 0.06) / 0.20, 0.0, 1.0)
			var e := eat * eat
			_prey.visible = struck and eat < 0.99 and not held
			var a := 4.4 * e
			var off := Vector3(sin(a), 0, cos(a)) * 15.0 * sin(e * PI)
			_prey.transform = Transform3D(toward(0.35 * lift) * Basis(Vector3.UP, -_roll + a * 1.3) * Basis(Vector3(1, 0, 0.6).normalized(), 0.9 * e) * Basis.from_scale(Vector3(lerpf(1.0, 0.05, e), 1, lerpf(1.0, 0.16, e))), Forge.place(_ground.x, _ground.y, 4 + 20 * lift) + off * S)
			tune(_prey, {"dim": lerpf(f.shade(), 0.95, lift) * (1.0 - 0.45 * e)})
		for i in 5:
			var g := i * TAU / 5 + floorf(now * 14.0) * 1.7
			var reach := lerpf(24.0, 52.0, open)
			tune(_bolts[i], {"a": place / S, "b": place / S + Vector3(cos(g) * reach, -10.0 * open, sin(g) * reach * 0.8), "t": now + i, "power": 0.9 * maxf(swell(t, 0.56, 0.62, FIRES - 0.02, FIRES), swell(t, HIT, HIT + 0.03, 1.06, 1.12)) * _alive() * float(i % 2 == int(now * 14.0) % 2)})
		tune(_spark, {"t": t - 1.17})
		_ripple(_wave, (t - 1.17) / 0.36, 0.3, 2.5, 1.5)
		Forge.dial(_halo, 0.36 * swell(t, 1.14, 1.18, 1.20, 1.44) * _alive())
		_shine.light_energy = 0.5 * swell(t, 1.14, 1.18, 1.22, 1.45) * _alive()
		_white.light_energy = 1.35 * up * (1.0 - gone)


	var _left_at := Vector3.INF
	## Punto de salida: la punta en el instante del disparo, aunque luego el baculo retroceda.
	func _launch(tip: Vector3) -> Vector3:
		return spot(0, 0, 40) + (_ahead() * Basis(Vector3.RIGHT, -0.16)) * Vector3(0, 0, 99) * 0.84 * S if tip != Vector3.INF else tip


## El mago de acero, de cuerpo entero, se levanta sobre su carta; forma la esfera en la mano, la lanza
## recta y estalla en una cupula de magia negra.
class Mage extends Body.Figure:
	const HIT := 0.88
	const ENDS := 2.0
	const BREAKS := 0.06
	const FIRES := 0.77
	const SIZE := 0.86
	var _body: Node3D
	var _staff: Node3D
	var _cloak: MeshInstance3D
	var _leds: ShaderMaterial
	var _gem: ShaderMaterial
	var _seal: MeshInstance3D
	var _bolts := []
	var _crawl := []
	var _dome: MeshInstance3D
	var _veil: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _drink: MultiMeshInstance3D
	var _rise: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _m := 1.0                      # lado con el que lanza: el del rival


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.62, 0.18, 1.0)))
		_m = -1.0 if _way.x <= 0.0 else 1.0
		_leds = f.lamp_paint(Color(0.75, 1.0, 0.95), 1.4)
		_gem = f.lamp_paint(Color(0.85, 1.0, 0.92), 0.9)
		_body = f.model(["k33 mage", _m], _build_body, Transform3D.IDENTITY, null, [_leds, _gem])
		for k: String in ["arm", "arm2"]: _limbs[k] = f.model(["k33 mage arm"], _build_arm, Transform3D.IDENTITY, _body, [_leds, _gem])
		for k: String in ["cuff", "cuff2"]: _limbs[k] = f.model(["k33 mage cuff"], _build_cuff, Transform3D.IDENTITY, _body, [_leds, _gem])
		_limbs["hand"] = f.model(["k33 mage hand"], _build_hand, Transform3D.IDENTITY, _body, [_leds, _gem])
		_limbs["fist"] = f.model(["k33 mage fist"], _build_fist, Transform3D.IDENTITY, _body, [_leds, _gem])
		_staff = f.model(["k33 staff"], _build_staff, Transform3D.IDENTITY, _body, [_leds, _gem])
		_cloak = _cloth(_body, {})
		_conjure()
		boost = dress.get("boost", 1.0)
		aim = dress.get("aim", 1.0)
		_seal = _circle()
		_dome = f.add(ball(1.0, 56), f.paint(ORB, {"tone": tone, "heat": 1.0}), Transform3D.IDENTITY, null, false)
		_veil = _floor(Vector2(190, 190), SWIRL, {"tone": tone, "hole": 0.36})
		_spark = sparks(200, _end + Vector3(0, 14, 0) * S, {"until": 0.10, "life": 0.7, "reach": 150.0, "spread": 1.2, "tone": tone, "power": 1.1})
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 20, 0) * S, 200, tone, 0.0)
		_drink = cubes(GATHER, 80, shades(tone), {"on": 0.0}, spot(0, 0, 60))
		_rise = cubes(RISE, 80, shades(tone), {"shape": Vector3(26 + 34 * dress.get("boost", 1.0), 30, 90), "on": 0.0}, spot(0, 0, 6))
		_smoke = smoke(50, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.20, 0.08, 0.34), "ring": 40.0, "until": 0.20, "life": 0.9, "climb": 34.0, "drift": 54.0, "size": 42.0, "power": 0.40})
		for i in 4: _bolts.append(bolt(Vector3.ZERO, Vector3.UP, 4.0, 1.3, tone.lerp(Color.WHITE, 0.4)))
		for i in 7: _crawl.append(bolt(Vector3.ZERO, Vector3.UP, 7.0, 1.9, tone.lerp(Color.WHITE, 0.4)))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.5, 2.0], [1.9, -4.0], [2.8, 6.0]])


	## De pie: Y hacia la cabeza, +Z el frente; los pies, en el origen. Como en su carta de Kaiba: azul noche y rojo.
	func _build_body(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var leg := Transform3D(Basis(Vector3.BACK, s * 0.09), Vector3(s * 4.6, 0, 0) * S)
			f.add(loft([[2, 2.6, 2.8, 2.8, 0], [10, 3.0, 3.4, 2.8, 0], [18, 3.6, 4.0, 3.0, 0], [25, 3.0, 2.8, 3.4, 0], [30, 3.7, 3.2, 4.0, 0], [40, 5.0, 4.6, 4.8, 0], [50, 5.6, 5, 5, 0]], 22), _navy(), leg * Transform3D(TALL, Vector3.ZERO), n)
			f.add(loft([[-4, 2.2, 3.4, 0.4, 0], [1, 2.9, 3.4, 0.4, 0], [7, 2.2, 2.2, 0.4, 0], [16, 0.2, 0.9, 0.2, 0.5]], 18), _navy(), leg, n)
			for q: Array in [[4.0, 3.0], [9.5, 3.4], [15.0, 3.9], [20.5, 3.8]]:
				f.add(f.ring(q[1], 0.62, 26), _red(), leg * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, q[0], 0) * S), n)
			var coil := []
			for j in 26:
				var u := j / 25.0
				coil.append(Vector3(s * 7.4 + s * cos(u * 13.0) * (0.3 + 3.0 * u), 29.5 + sin(u * 13.0) * (0.3 + 3.0 * u), 4.6 - 0.9 * u))
			_wire(n, coil, 0.55, _red())
			# Hombreras en punta, dos por lado, y el solapado de la capucha.
			_shell(n, [[-5, 5.5, 4.5, 2, 0], [2, 8.4, 6.6, 2, 0.4], [10, 8.6, 5.6, 1.6, 0.6], [18, 5.6, 3.2, 1.0, 1.4], [29, 0.3, 0.3, 0.3, 5.5]], s, Vector3(s * 9.5, 76, -0.5), 0.10, _navy(), _red())
			_shell(n, [[-3, 5.0, 3.0, 2, 0], [5, 7.4, 4.0, 1.6, 0], [13, 6.2, 3.0, 1.2, -0.4], [24, 0.3, 0.3, 0.3, -1.4]], s, Vector3(s * 10.0, 71, 0.5), -0.36, _navy(), _red())
			_trimmed(n, _both([[5.2, 2.6], [8.2, 4.4], [9.4, -2], [7.0, -11], [2.6, -16], [5.3, -5]], s), 1.6, _navy(), _red(), Vector3(0, 84, 2.6), Basis(Vector3.UP, s * 0.34), 0.5)
			_trimmed(n, _both([[0.2, -13], [0.2, -4], [6.5, 3], [11.5, 1], [8.6, -6]], s), 1.5, _ink(), _red(), Vector3(0, 74, 5.2), Basis(Vector3.UP, s * 0.16) * Basis(Vector3.RIGHT, -0.12), 0.5)
			# Mechones rubios a los lados de la cara.
			_taper(n, [Vector3(s * 3.2, 89, 5.8), Vector3(s * 5.0, 84, 7.4), Vector3(s * 4.0, 77, 7.6), Vector3(s * 5.6, 68, 9.0)], 1.5, 0.12, _hair(), 16, 0.9, 0.6)
			_taper(n, [Vector3(s * 1.6, 89.5, 6.4), Vector3(s * 2.8, 86.5, 7.4), Vector3(s * 2.0, 84.0, 7.4), Vector3(s * 0.9, 82.4, 7.2)], 0.9, 0.1, _hair(), 10, 0.9, 0.6)
			f.add(ball(1.0, 14), f.slot(0), Transform3D(Basis(Vector3.BACK, s * 0.30) * Basis.from_scale(Vector3(1.15, 0.42, 0.5)), Vector3(s * 1.75, 84.4, 5.7) * S), n, false)
			_plate(n, _both([[0.6, 0.2], [2.9, 1.5], [2.9, 0.9], [0.6, -0.5]], s), 0.5, _ink(), Vector3(0, 85.2, 5.4), Basis(Vector3.UP, s * 0.28), 0.1)   # ceja
		# Cara, cuello y cuerpo.
		f.add(loft([[77.2, 0.9, 1, 2.4, -2.6], [78.6, 2.2, 3, 3.4, -1.8], [81, 3.7, 4, 5.0, -0.6], [84, 4.5, 5, 5.7, 0], [88, 4.8, 5, 6.0, 0], [91, 4.0, 4, 5, 0]], 28), _skin_(), Transform3D(TALL, Vector3.ZERO), n)
		_taper(n, [Vector3(0, 84.8, 5.5), Vector3(0, 83.6, 6.6), Vector3(0, 82.8, 6.9), Vector3(0, 81.7, 6.0)], 0.35, 0.62, _skin_(), 6)
		f.add(loft([[47, 7.4, 5.4, 5.6, 0], [52, 6.0, 4.4, 4.8, 0], [57, 6.4, 4.6, 5.0, 0], [64, 9.4, 5.6, 6.0, 0], [70, 11.2, 6, 6.2, 0], [75, 9.6, 5.2, 5, 0], [78, 5, 3.6, 3.4, 0], [81, 3.0, 3, 2.8, 0]], 28), _navy(), Transform3D(TALL, Vector3.ZERO), n)
		for k in 3:   # faja en pico
			_plate(n, [[-8.0 + k, 3.0], [0, -1.4], [8.0 - k, 3.0], [7.6 - k, -0.6], [0, -5.6], [-7.6 + k, -0.6]], 1.0, _navy() if k % 2 == 0 else _ink(), Vector3(0, 55 - k * 2.9, 4.2 + k * 0.7), Basis.IDENTITY, 0.5)
		_plate(n, [[-5.0, 0], [5.0, 0], [4.6, -26], [0, -38], [-4.6, -26]], 1.4, _navy(), Vector3(0, 50, 6.0), Basis(Vector3.RIGHT, -0.08))
		_plate(n, [[-4.2, 1], [-1.2, -4], [-1.2, -20], [-2.8, -19], [0, -28], [2.8, -19], [1.2, -20], [1.2, -4], [4.2, 1], [0, -2.4]], 0.9, _red(), Vector3(0, 47, 7.5), Basis(Vector3.RIGHT, -0.08), 0.3)
		_wire(n, [Vector3(-6.2, 72, 6.0), Vector3(-2.4, 67, 7.6), Vector3(0, 60, 7.2), Vector3(2.4, 67, 7.6), Vector3(6.2, 72, 6.0)], 0.6, _red())
		# Capucha: una punta alta detras del sombrero.
		var fin := [[-10, 0], [-11.5, 13], [-8.5, 28], [-3.0, 47], [3.5, 30], [9.5, 15], [10, 0]].map(func(p: Array) -> Array: return [p[0] * -_m - 3.0 * _m, p[1]])
		_trimmed(n, fin, 1.6, _ink(), _red(), Vector3(0, 80, -4.6), Basis(Vector3.RIGHT, -0.14), 0.75)
		_trimmed(n, fin.map(func(p: Array) -> Array: return [p[0] * 0.98, p[1] * 0.98]), 1.6, _navy(), _red(), Vector3(0, 80, -6.6), Basis(Vector3.RIGHT, -0.14), 0.6)
		# Sombrero: cono que se dobla, con sus anillos rojos y el borde en pico sobre la frente.
		var hat := [Vector3(0, 87.5, 0), Vector3(0, 104, -1), Vector3(_m * 1.0, 116, -3), Vector3(_m * 12.0, 129, -7)]
		_taper(n, hat, 7.6, 0.2, _navy(), 28, 0.82)
		for u: float in [0.17, 0.34, 0.51, 0.67, 0.82]:
			var c := curve(hat[0], hat[1], hat[2], hat[3], u)
			var up_ := Forge.span(c, curve(hat[0], hat[1], hat[2], hat[3], u + 0.03)).basis.orthonormalized()
			f.add(f.ring(lerpf(7.6, 0.2, pow(u, 0.82)) + 0.15, 0.66, 30), _red(), Transform3D(Basis(Vector3.RIGHT, 0.20) * up_, c * S), n)
		_plate(n, [[-6.4, 4], [6.4, 4], [6.6, 0.4], [3.4, 0.6], [0, -2.6], [-3.4, 0.6], [-6.6, 0.4]], 1.2, _navy(), Vector3(0, 89.0, 5.6), Basis(Vector3.RIGHT, -0.10), 0.5)
		_wire(n, [Vector3(-8.0, 84, 2.0), Vector3(-7.4, 88.2, 4.2), Vector3(-6.0, 89.6, 6.2), Vector3(-3.2, 89.4, 7.3), Vector3(0, 86.5, 7.9), Vector3(3.2, 89.4, 7.3), Vector3(6.0, 89.6, 6.2), Vector3(7.4, 88.2, 4.2), Vector3(8.0, 84, 2.0)], 0.7, _red())


	## Brazo y antebrazo: el eje en Y, centrados.
	func _build_arm(n: Node3D) -> void:
		f.add(f.tube(3.7, 3.0, 19, 20), _navy(), Transform3D.IDENTITY, n)
		f.add(f.ring(3.4, 0.6, 24), _red(), Transform3D(Basis.IDENTITY, Vector3(0, 7.6, 0) * S), n)


	func _build_cuff(n: Node3D) -> void:
		f.add(ball(3.1, 18), _navy(), Transform3D(Basis.IDENTITY, Vector3(0, -9.4, 0) * S), n)
		f.add(f.tube(3.4, 2.5, 19, 20), _navy(), Transform3D.IDENTITY, n)
		for q: Array in [[-6.4, 3.6], [5.0, 2.9], [8.6, 2.9]]: f.add(f.ring(q[1], 0.65, 24), _red(), Transform3D(Basis.IDENTITY, Vector3(0, q[0], 0) * S), n)


	## Mano abierta: los dedos a +Y, la palma a +Z.
	func _build_hand(n: Node3D) -> void:
		f.add(loft([[-0.5, 2.0, 1.4, 1.4], [3, 3.2, 1.5, 1.5], [7, 3.3, 1.2, 1.2], [8, 2.8, 0.8, 0.8]], 18, 0.8), _skin_(), Transform3D(TALL, Vector3.ZERO), n)
		for k in 4:
			var a := (k - 1.5) * 0.26
			var way := Vector3(sin(a), cos(a), 0.12).normalized()
			var root := Vector3((k - 1.5) * 1.6, 7.0, 0)
			var long := 8.6 if k in [1, 2] else 7.2
			_taper(n, [root, root + way * long * 0.4, root + way * long * 0.75, root + (way + Vector3(0, 0, 0.35)).normalized() * long], 0.95, 0.45, _skin_(), 8)
		_taper(n, [Vector3(2.2, 1.8, 0), Vector3(5.0, 3.4, 0.6), Vector3(6.4, 5.4, 1.2), Vector3(6.8, 8.4, 2.0)], 1.15, 0.45, _skin_(), 8)


	## Puño cerrado alrededor de Z.
	func _build_fist(n: Node3D) -> void:
		f.add(ball(1.0, 18), _skin_(), Transform3D(Basis.from_scale(Vector3(3.4, 3.4, 4.0)), Vector3.ZERO), n)
		for k in 4: f.add(f.tube(1.10, 1.10, 5.2, 12), _skin_(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 2.4, -3.0 + k * 2.0) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.30, 0.25) * left
		var gone := smoothstep(1.40, 1.72, t)
		var out := up * (1.0 - gone)
		# De cara a quien mira, recostado: los pies en su carta y la cabeza hacia el fondo.
		var lean := 0.68
		var head := Vector3(0, sin(lean), -cos(lean))
		var face := Vector3(0, cos(lean), sin(lean))
		var wind := swell(t, 0.62, 0.73, FIRES - 0.02, FIRES + 0.02)
		var thrust := swell(t, FIRES - 0.02, FIRES + 0.03, 1.10, 1.36)
		var sway := Basis(Vector3.BACK, -_m * (0.10 * thrust - 0.09 * wind) + 0.012 * sin(now * 2.6)) * Basis(Vector3.UP, _m * (0.24 * thrust - 0.30 * wind))
		var stand := Basis(Vector3.RIGHT, head, face) * sway
		var foot := spot(0, 34, 4) + head * (-118.0 * (1.0 - out) + 1.2 * sin(now * 3.1)) * SIZE * S
		stand = stand * Basis(Vector3.UP, atan2(_way.x, _way.y) * aim * smoothstep(0.30, 0.54, t) * (1.0 - smoothstep(1.24, 1.46, t)))
		_body.transform = Transform3D(stand.scaled_local(Vector3.ONE * SIZE), foot)
		_body.visible = out > 0.02
		tune(_cloak, {"t": now, "gust": 0.25 * smoothstep(0.4, 0.7, t) + 0.75 * thrust, "top": 51.0})
		# Brazo que lanza: se alza, coge impulso y se estira hacia el rival.
		var inv := _body.transform.affine_inverse()
		var goal_ := (inv.basis * (_end - _body.transform * (Vector3(_m * 14, 74, 4) * S))).normalized()
		var raise := smoothstep(0.24, 0.46, t) * (1.0 - smoothstep(1.24, 1.46, t))
		var low := Vector3(_m * 24, 46, 8)
		var high := Vector3(_m * 30, 92, 15)
		var back := Vector3(_m * 18, 96, 6)
		var far_ := Vector3(_m * 14, 74, 4) + goal_ * 36.0
		var wrist := low.lerp(high, raise).lerp(back, wind).lerp(far_, thrust)
		wrist = _limb(["arm", "cuff"], Vector3(_m * 14, 73, 2), wrist, Vector3(_m * 0.7, -1, -0.2))
		var point := Vector3(_m * 0.35, 1.0, 0.1).lerp(Vector3(_m * 0.2, 1, 0.3), raise).lerp(goal_, thrust).normalized()
		_limbs["hand"].transform = Transform3D(_square(Vector3(-_m, 0.1, 0) if thrust < 0.5 else Vector3(-_m * 0.4, 1, 0), point.cross(Vector3(-_m, 0, 0.01)).normalized() * 0.001 + Vector3(0, 0, 1) - point * point.z), wrist * S)
		_limbs["hand"].basis = _fingers(point, Vector3(0, 0, 1))
		# El otro sujeta el baculo.
		var grip := Vector3(-_m * 30, 60 + 5 * raise, 13)
		grip = _limb(["arm2", "cuff2"], Vector3(-_m * 14, 73, 2), grip, Vector3(-_m * 0.8, -1, -0.3))
		var rod_ := Vector3(-_m * (0.20 + 0.14 * thrust), 1.0, 0.10).normalized()
		_staff.transform = Transform3D(look(rod_, Vector3(0, 0, 1)).scaled_local(Vector3.ONE * 0.64), grip * S)
		_limbs["fist"].transform = Transform3D(look(rod_, Vector3(0, 0, 1)), grip * S)
		_leds.set_shader_parameter("power", 0.9 + 1.2 * smoothstep(0.4, 0.72, t) - 0.8 * smoothstep(1.0, 1.4, t))
		_gem.set_shader_parameter("power", 1.0)
		# La esfera nace en la palma, vuela recta y estalla.
		var palm: Vector3 = _body.transform * ((wrist + point * 21.0) * S)
		var fly := clampf((t - FIRES - 0.01) / (HIT - FIRES - 0.01), 0.0, 1.0)
		var rest := _end + Vector3(0, 14, 0) * S
		var grow := land(t, 0.36, 0.66, 0.5) * left
		var place := palm.lerp(rest, pow(fly, 1.3))
		var burst := t >= HIT and (struck or held)
		_hold_orb(place, 0.0 if t >= HIT else 10.0 * grow * (1.0 + 0.05 * sin(now * 23.0)), 2.3, 0.0 if t >= HIT else 0.8 * grow, toward(0.5))
		for k in 2:
			stretch(_tail[k], palm, place)
			Forge.dial(_tail[k], [0.35, 0.9][k] * swell(t, FIRES, FIRES + 0.03, HIT, HIT + 0.14) * left)
		_drink.position = palm
		tune(_drink, {"t": now, "on": 1.1 * swell(t, 0.36, 0.48, 0.66, FIRES) * left})
		for i in 4:
			var g := i * TAU / 4 + floorf(now * 14.0) * 1.7
			tune(_bolts[i], {"a": place / S, "b": place / S + Vector3(cos(g) * 23, 4, sin(g) * 19), "t": now + i, "power": 0.9 * swell(t, 0.50, 0.58, HIT - 0.02, HIT) * left * float(i % 2 == int(now * 14.0) % 2)})
		tune(_seal, {"t": now, "open": lerpf(0.25, 1.0, land(t, 0.06, 0.30, 0.2)), "power": 0.85 * swell(t, 0.06, 0.2, 1.30, 1.66) * left})
		tune(_grand, {"t": -now, "open": lerpf(0.4, 1.0, land(t, 0.16, 0.44, 0.35)), "power": 0.95 * swell(t, 0.16, 0.30, 1.30, 1.66) * left})
		tune(_rise, {"t": now, "on": 1.0 * maxf(swell(t, 0.06, 0.12, 0.60, 1.10) * (0.4 + 0.6 * boost), swell(t, 1.42, 1.50, 1.62, 1.74)) * left})
		# Cupula de magia negra.
		var b := t - HIT
		var swell_ := 46.0 * (1.0 - pow(1.0 - clampf(b / 0.18, 0.0, 1.0), 3.0)) * (1.0 + 0.02 * sin(now * 40.0))
		var melt := smoothstep(0.20, 0.52, b)
		_dome.visible = burst and melt < 0.99
		_dome.transform = Transform3D(Basis.from_scale(Vector3(1, 0.62, 1) * maxf(swell_, 0.01)), _end + Vector3(0, 1, 0) * S)
		tune(_dome, {"t": now * 1.4, "heat": 0.75, "gone": 0.95 * melt})
		tune(_veil, {"t": now, "power": 0.65 * swell(b, 0.02, 0.10, 0.24, 0.50) * _alive() if _end.y <= 0.0 else 0.0})
		for i in 7:
			var g := i * TAU / 7 + floorf(now * 12.0) * 0.9
			var w := swell_ * 1.0
			var one := _end / S + Vector3(cos(g) * w, 2, sin(g) * w)
			var two := _end / S + Vector3(cos(g + 0.9) * w * 0.4, w * 0.60, sin(g + 0.9) * w * 0.4)
			tune(_crawl[i], {"a": one, "b": two, "t": now + i, "power": 0.9 * swell(b, 0.04, 0.08, 0.24, 0.34) * _alive()})
		tune(_spark, {"t": b})
		tune(_smoke, {"t": b - 0.08})
		_ripple(_wave, (b - 0.02) / 0.42, 0.8, 3.0, 1.4)
		Forge.dial(_halo, 0.26 * swell(b, 0.0, 0.05, 0.14, 0.40) * _alive())
		if not _parts.is_empty(): _scatter(b - 0.22 if struck else -1.0, 44.0, 40.0)
		_shine.light_energy = 0.45 * swell(b, 0.0, 0.05, 0.2, 0.5) * _alive()
		_white.light_energy = 1.5 * out

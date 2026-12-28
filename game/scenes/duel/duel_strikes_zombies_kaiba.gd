extends RefCounted
## Armas de los zombis de Kaiba: muerto viviente (Pen K30), linterna de almas (K32) y moto calavera (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Muerto viviente: la infeccion corre por la mesa, dos manos de hueso rompen el suelo y sujetan la
## carta, y una calavera de acero oxidado la muerde. Arranca un trozo y el resto se pudre desde ahi.
class Undead extends Base.Blow:
	const HIT := 0.76
	const ENDS := 2.0
	const BREAKS := 0.0
	const SIZE := 1.16
	const BITE := 16.0                 # radio de la mordida
	## Venas de podredumbre que avanzan por la mesa y se abren bajo el rival.
	const VEINS := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float t = 0.0;
uniform float shown = 0.0;
uniform float power = 1.0;
uniform float far = 130.0;
uniform vec2 size = vec2(120.0, 190.0);
uniform vec3 tone : source_color;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.0)) * size;
	vec2 q = p + 11.0 * vec2(noise(p * 0.06 + 3.0) - 0.5, noise(p * 0.06 + 11.0) - 0.5);
	float along = p.y / far;
	float wide = mix(9.0, 50.0, smoothstep(0.52, 0.95, along)) * (1.0 - smoothstep(1.12, 1.45, along)) + 9.0 * (noise(vec2(p.y * 0.12, step(0.0, p.x) * 7.0)) - 0.5);
	float edge = wide - abs(p.x + 10.0 * sin(p.y * 0.05));
	float front = shown * size.y * 1.1 - p.y - 16.0 * noise(vec2(p.x * 0.16, 2.0));
	float d = min(edge, front);
	if (d < 0.0) discard;
	float a = abs(noise(q * 0.13) * 2.0 - 1.0);
	float b = abs(noise(q * 0.30 + 5.0) * 2.0 - 1.0);
	float thick = smoothstep(0.34, 0.10, a);
	float vein = max(smoothstep(0.13, 0.02, a), 0.55 * smoothstep(0.12, 0.02, b) * smoothstep(0.75, 0.3, a));
	float beat = 0.55 + 0.45 * sin(p.y * 0.12 - t * 11.0);
	vec3 rot = mix(vec3(0.012, 0.030, 0.012), vec3(0.05, 0.10, 0.03), noise(q * 0.5));
	float tip = smoothstep(9.0, 0.0, front) * smoothstep(0.0, 1.0, shown) * (1.0 - step(0.999, shown));
	ALBEDO = mix(rot, tone * (0.14 + 0.50 * beat), vein) + tone * tip * 0.4;
	ALPHA = clamp(max(thick * 0.85, vein) + 0.35 * tip, 0.0, 1.0) * smoothstep(0.0, 5.0, edge) * power;
}
"""
	var _dn: float                     # hacia quien mira la pantalla, en Z
	var _veins: MeshInstance3D
	var _cracks := []                  # [plano, cuando se abre]
	var _rubble := []
	var _hands := []                   # {hand, arm, fingers, side}
	var _skull: Node3D
	var _jaw: Node3D
	var _spine := []
	var _chunk: Node3D
	var _prey: Node3D
	var _skin: ShaderMaterial
	var _flesh: ShaderMaterial
	var _leds: ShaderMaterial
	var _eyes: ShaderMaterial
	var _halo: MeshInstance3D
	var _breath: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _spores: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.36, 1.0, 0.22)))
		_dn = facing
		_leds = f.lamp_paint(tone, 0.9)
		_eyes = f.lamp_paint(tone.lerp(Color.WHITE, 0.25), 1.6)
		var floor_ := PlaneMesh.new()
		floor_.size = Vector2(120, _far + 60) * S
		_veins = f.add(floor_, f.paint(VEINS, {"tone": tone, "far": _far, "size": Vector2(120, _far + 60)}), Transform3D(_ahead(), _path((_far + 60) * 0.5 / _far, 1.5)), null, false)
		for q: Array in [[-44, 8, 74, 0.26], [44, 8, 74, 0.30], [0, -58, 112, 0.40]]:
			var hole := PlaneMesh.new()
			hole.size = Vector2(q[2], q[2]) * S
			var spot_ := _by(q[0], q[1], 1.9)
			_cracks.append([f.add(hole, f.paint(Base.CRACKS, {"tone": tone}), Transform3D(Basis(Vector3.UP, q[0] * 0.3), spot_), null, false), q[3]])
			var stones := _chunks(f.box(5.2, 4.6, 4.2, 1.0), 28, {"size": 0.55, "spin": 8.0, "deep": Color(0.06, 0.07, 0.07), "bright": Color(0.34, 0.37, 0.36)})
			stones.position = spot_
			_rubble.append([stones, q[3]])
		for s: float in [-1.0, 1.0]: _hands.append(_grow_hand(s))
		_skull = f.model(["k30 skull"], _build_skull, Transform3D.IDENTITY, null, [_leds, _eyes])
		_jaw = f.model(["k30 jaw"], _build_jaw, Transform3D.IDENTITY, _skull, [_leds, _eyes])
		for i in 7: _spine.append(f.model(["k30 vertebra"], _build_vertebra, Transform3D.IDENTITY, null, [_leds]))
		_halo = f.halo(Vector3.ZERO, 90, tone, 0.0)
		_breath = smoke(40, Vector3.ZERO, {"tone": Color(0.26, 0.58, 0.20), "loops": true, "until": 99.0, "ring": 14.0, "life": 0.8, "climb": 30.0, "drift": 26.0, "size": 30.0, "power": 0.0})
		_dust = smoke(50, _by(0, -50, 2), {"tone": Color(0.36, 0.40, 0.32), "ring": 34.0, "until": 0.2, "life": 0.8, "climb": 22.0, "drift": 44.0, "size": 36.0, "power": 0.28})
		_spores = cubes(RISE, 90, shades(tone), {"shape": Vector3(26, 37, 70), "on": 0.0}, Forge.place(goal.x, goal.y, 2))
		_spark = sparks(110, _by(0, -20, 8), {"until": 0.05, "life": 0.45, "reach": 80.0, "fall": 60.0, "spread": 1.1, "wide": 0.8, "tone": tone, "power": 1.2})


	## Sitio alrededor del golpe: `side` a la derecha de la pantalla, `low` hacia abajo.
	func _by(side: float, low: float, high: float) -> Vector3:
		return Forge.place(_ground.x + side * _dn, _ground.y + low * _dn, high)


	func take(art: Texture2D, roll: float) -> void:
		var turn := Basis(Vector3.UP, -roll)
		var there := turn.inverse() * Vector3(2.0 * _dn, 0, -27.0 * _dn)
		var bite := Vector2(there.x, there.z)
		_skin = f.paint(Base.BITTEN, {"art": art, "bite": bite, "from": bite, "radius": BITE, "tone": tone, "dim": 0.9})
		_flesh = f.paint(Base.BITTEN, {"art": art, "from": bite, "tone": tone, "dim": 0.9, "sick": 0.18})
		_prey = f.hub(Forge.place(_ground.x, _ground.y, 2.6))
		_prey.basis = turn
		var whole := PackedVector2Array([Vector2(-25, -36), Vector2(25, -36), Vector2(25, 36), Vector2(-25, 36)])
		piece(whole, _skin, _prey)
		_chunk = f.hub()
		var round_ := PackedVector2Array()
		for p: Vector2 in Forge.ngon(BITE - 1.0, 18): round_.append(p + bite)
		for bit: PackedVector2Array in Geometry2D.intersect_polygons(round_, whole):
			var item := piece(bit, _flesh, _chunk)
			item.basis = turn
			item.position = -(turn * Vector3(bite.x, 0, bite.y)) * S


	# --- huesos --------------------------------------------------------------------------------

	func _bone() -> ShaderMaterial: return f.metal(Color(0.56, 0.52, 0.37), 0.56, 1.0, 0.35)
	func _rust() -> ShaderMaterial: return f.metal(Color(0.34, 0.24, 0.15), 0.60, 1.0, 0.6)


	## Hueso entre dos puntos, con sus cabezas.
	func _shaft(n: Node3D, a: Vector3, b: Vector3, thick: float, paint: Material) -> void:
		f.rod(a * S, b * S, thick, paint, n)
		for p: Vector3 in [a, b]: f.add(ball(thick * 1.55, 14), paint, Transform3D(Basis.IDENTITY, p * S), n)


	## Chapa puesta de pie que mira a +Z: `points`, vista de frente (x, y).
	func _plate(n: Node3D, points: Array, z: float, thick: float, paint: Material, bevel := 1.2, shadow := true) -> void:
		var poly := PackedVector2Array()
		for p: Array in points: poly.append(Vector2(p[0], -p[1]))
		f.add(f.prism(poly, 0, thick, bevel, true), paint, Transform3D(UPRIGHT, Vector3(0, 0, z) * S), n, shadow)


	## Craneo: mira a +Z, con la nuca encima del origen. slot 0, grietas; slot 1, ojos.
	func _build_skull(n: Node3D) -> void:
		var bone := _bone()
		var old := f.metal(Color(0.36, 0.32, 0.22), 0.62, 1.0, 0.35)
		var hollow := f.metal(Color(0.008, 0.012, 0.008), 1.0, 0.0, 0.0)
		f.add(ball(23, 44), bone, Transform3D(Basis.from_scale(Vector3(1.0, 0.78, 1.06)), Vector3(0, 11, -6) * S), n)
		f.add(ball(15, 30), old, Transform3D(Basis.from_scale(Vector3(1.22, 0.85, 1.05)), Vector3(0, 0, -10) * S), n)
		# Cara por capas: frente, sienes hundidas, maxilar estrecho.
		_plate(n, [[-16, 18], [16, 18], [20.5, 9], [19, 0], [13, -5], [10.5, -18], [-10.5, -18], [-13, -5], [-19, 0], [-20.5, 9]], 5, 11, old, 3.6)
		_plate(n, [[-4, 5], [4, 5], [6, -5], [9.6, -10], [9.0, -18.5], [-9.0, -18.5], [-9.6, -10], [-6, -5]], 13, 6.0, bone, 2.0)   # tabique y maxilar
		for s: float in [-1.0, 1.0]:
			# Cuenca en punta, como con el ceño fruncido, y la ascua dentro.
			_plate(n, [[s * 2.8, 2.6], [s * 5.4, -3.4], [s * 12.6, -3.8], [s * 17.4, 1.6], [s * 17.0, 8.6], [s * 9.0, 7.2]], 15.6, 1.0, hollow, 0.3)
			f.add(ball(2.1, 16), f.slot(1), Transform3D(Basis.IDENTITY, Vector3(s * 9.4, 1.2, 17.2) * S), n, false)
			_plate(n, [[s * 1.0, 2.2], [s * 1.6, 8.0], [s * 10, 13.5], [s * 20.5, 14.5], [s * 21, 9.6], [s * 10.5, 7.6]], 14, 9.0, bone, 2.4)   # ceja
			_shaft(n, Vector3(s * 20.5, -1.5, 0), Vector3(s * 15.5, -5.5, 13.5), 2.3, bone)   # pomulo
			_shaft(n, Vector3(s * 15.5, -5.5, 13.5), Vector3(s * 9.4, -8.5, 17), 2.1, bone)
			_plate(n, [[s * 10.2, -9.5], [s * 14.5, -7.6], [s * 13.0, -14], [s * 10.4, -17]], 12.4, 1.4, hollow, 0.2)   # mejilla hueca
			f.add(ball(4.4, 16), _rust(), Transform3D(Basis.IDENTITY, Vector3(s * 19.4, -6, -3) * S), n)   # bisagra
			stud(Vector3(s * 22.4, -6, -3) * S, 1.2, n)
			var pipe := []
			for k in 10: pipe.append(Vector3(s * (14 + 7 * sin(k * 0.35)), -4 - k * 2.4, -12 - 3 * sin(k * 0.6)) * S)
			f.add(Forge.hose(pipe, 1.3, 10), rubber(), Transform3D.IDENTITY, n)
		_plate(n, [[0, 1.5], [3.3, -5.6], [1.0, -4.6], [0, -6.4], [-1.0, -4.6], [-3.3, -5.6]], 18.4, 1.0, hollow, 0.2)   # nariz
		for k in 9:   # dientes: torcidos, y falta uno
			if k == 6: continue
			var a := (k - 4) * 0.27
			var long: float = [6.4, 7.4, 10.8, 7.2, 8.4, 6.6, 0.0, 9.6, 6.0][k]
			var tilt := Basis(Vector3.BACK, [0.10, -0.12, 0.05, 0.14, -0.08, 0.04, 0.0, -0.16, 0.08][k])
			f.add(f.tube(0.3, 2.0, long, 7), f.metal(Color(0.74, 0.70, 0.50), 0.42, 0.9, 0.3), Transform3D(Basis(Vector3.UP, a) * tilt, Vector3(sin(a) * 11.4, -16.5 - long / 2, 6.0 + cos(a) * 11.0) * S), n)
		# Craneo roto: el boquete deja ver la podredumbre encendida, con grietas que salen de el.
		var cap := func(x: float, z: float, up: float) -> Vector3:
			var q := Vector3(x / 23.0, 0, (z + 6) / 24.4)
			return Vector3(x, 11 + 17.94 * sqrt(maxf(1.0 - q.x * q.x - q.z * q.z, 0.0)) + up, z)
		var rim := []
		for k in 11:
			var a := k * TAU / 11
			var r := 7.4 + 1.9 * sin(k * 2.3)
			rim.append(cap.call(-9.5 + cos(a) * r, 0.5 + sin(a) * r * 0.9, 0.35))
		var mid: Vector3 = cap.call(-9.5, 0.5, 0.2)
		var tool := Forge._start()
		for k in 11: Forge.face(tool, [mid * S, rim[k] * S, rim[(k + 1) % 11] * S, rim[(k + 1) % 11] * S], Vector3.UP)
		f.add(tool.commit(), hollow, Transform3D.IDENTITY, n, false)
		for k in 11: f.rod(rim[k] * S, rim[(k + 1) % 11] * S, 0.8, old, n)
		for q: Vector2 in [Vector2(-11, -1), Vector2(-7.4, 1.6), Vector2(-9.6, 4), Vector2(-12.4, 2.6)]: f.add(ball(2.5, 12), f.slot(0), Transform3D(Basis.from_scale(Vector3(1.1, 0.5, 1)), (cap.call(q.x, q.y, 0.3) as Vector3) * S), n, false)
		for q: Array in [[Vector2(-3, 4), Vector2(1, 6), Vector2(2.4, 10), Vector2(6, 11.5)], [Vector2(-4, -4), Vector2(0, -8), Vector2(5, -9), Vector2(7, -14)], [Vector2(-14, 6), Vector2(-15, 9.5), Vector2(-13, 12)]]:
			for k in q.size() - 1: f.rod((cap.call(q[k].x, q[k].y, 0.0) as Vector3) * S, (cap.call(q[k + 1].x, q[k + 1].y, 0.0) as Vector3) * S, 0.62, hollow, n)
		# Parche de chapa atornillado.
		var patch := Transform3D(Basis(Vector3.BACK, -0.55) * Basis(Vector3.RIGHT, 0.14), Vector3(12.0, 26.2, 0) * S)
		f.add(f.prism(PackedVector2Array([Vector2(-6, -7), Vector2(6, -8), Vector2(7, 6), Vector2(-5, 7)]), 0, 1.6, 0.6, true), _rust(), patch, n)
		for q: Vector2 in [Vector2(-4, -5), Vector2(4, -5.6), Vector2(4.6, 3.6), Vector2(-3, 4.6)]: stud(patch * (Vector3(q.x, 1.6, q.y) * S), 1.0, n)


	## Mandibula: gira en su bisagra, que es el origen.
	func _build_jaw(n: Node3D) -> void:
		var bone := _bone()
		for s: float in [-1.0, 1.0]:
			_shaft(n, Vector3(s * 18.4, 0, 0), Vector3(s * 13.4, -14, 6), 2.6, bone)
			_shaft(n, Vector3(s * 13.4, -14, 6), Vector3(s * 6.4, -16, 19), 2.7, bone)
		f.add(f.prism(PackedVector2Array([Vector2(-8.5, 13), Vector2(8.5, 13), Vector2(7, 23), Vector2(3, 25), Vector2(-3, 25), Vector2(-7, 23)]), -20, -13.4, 2.0, true), bone, Transform3D.IDENTITY, n)
		for k in 8:
			var a := (k - 3.5) * 0.28
			var long: float = [5.4, 9.2, 6.0, 7.0, 5.0, 6.6, 9.8, 5.4][k]
			f.add(f.tube(1.8, 0.35, long, 7), f.metal(Color(0.74, 0.70, 0.50), 0.42, 0.9, 0.3), Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 10.4, -13.4 + long / 2, 9.0 + cos(a) * 11.6) * S), n)
		f.add(f.prism(PackedVector2Array([Vector2(-6, 2), Vector2(6, 2), Vector2(5, 19), Vector2(-5, 19)]), -14.6, -13.4, 0.4, true), f.slot(0), Transform3D.IDENTITY, n, false)


	func _build_vertebra(n: Node3D) -> void:
		f.add(f.tube(5.6, 4.8, 7, 14), _bone(), Transform3D.IDENTITY, n)
		f.add(f.tube(3.2, 3.2, 10, 12), _rust(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]: f.add(f.tube(1.9, 0.4, 9, 8), _bone(), Transform3D(Basis(Vector3.BACK, s * -1.25), Vector3(s * 8, 0.5, 0) * S), n)
		f.add(f.ring(3.8, 0.5, 18), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 4.4, 0) * S), n, false)


	## Mano de esqueleto: dedos a +Z, dorso a +Y. Cada dedo, tres huesos que se doblan.
	func _grow_hand(s: float) -> Dictionary:
		var hand := f.model(["k30 bones", s], _build_bones.bind(s), Transform3D.IDENTITY, null, [_leds])
		var arm := f.model(["k30 radius"], _build_radius, Transform3D.IDENTITY, null, [_leds])
		var fingers := []
		for q: Array in [[-8.4, 15, -0.20, 0.88], [-2.9, 17, -0.06, 1.05], [2.9, 16.6, 0.08, 1.0], [8.0, 14, 0.24, 0.82], [-9.5 * s, 3, -0.95 * s, 0.80]]:
			var above: Node3D = f.hub(Vector3(q[0], 0, q[1]) * S, hand)
			var joints := []
			for k in 3:
				var joint := f.hub(Vector3.ZERO if k == 0 else Vector3(0, 0, [12.0, 9.0][k - 1] * q[3]) * S, above)
				f.model(["k30 phalanx", k, q[3]], _build_phalanx.bind(k, [12.0, 9.0, 10.0][k] * q[3]), Transform3D.IDENTITY, joint, [_leds])
				joints.append(joint)
				above = joint
			fingers.append([joints, q[2]])
		return {"hand": hand, "arm": arm, "fingers": fingers, "side": s}


	func _build_bones(n: Node3D, s: float) -> void:
		var bone := _bone()
		for q: Array in [[-3, -8.4, 15], [-1.2, -2.9, 17], [1.2, 2.9, 16.6], [3, 8.0, 14]]: _shaft(n, Vector3(q[0], 0, 0), Vector3(q[1], 0, q[2]), 1.5, bone)
		_shaft(n, Vector3(-2 * s, 0, -1), Vector3(-9.5 * s, 0, 3), 1.6, bone)
		for q: Vector2 in [Vector2(-3, -1), Vector2(1, -2.4), Vector2(3.6, 0), Vector2(0, 1.4)]: f.add(ball(2.7, 12), _rust(), Transform3D(Basis.IDENTITY, Vector3(q.x, 0, q.y) * S), n)
		f.add(f.tube(4.6, 4.6, 2.4, 18), steel(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -5) * S), n)


	## Cubito y radio, de la muñeca hacia atras (-Z), con jirones de cable.
	func _build_radius(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]: _shaft(n, Vector3(s * 2.6, 0, -6), Vector3(s * 4.2, 0, -62), 1.9, _bone())
		for z: float in [-20.0, -40.0]: f.add(f.tube(6.0, 6.0, 3, 16), _rust(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3(1.15, 1, 0.75)), Vector3(0, 0, z) * S), n)
		var wire := []
		for k in 12: wire.append(Vector3(5 * sin(k * 0.9), 2.4 + 1.5 * cos(k * 0.9), -6 - k * 4.5) * S)
		f.add(Forge.hose(wire, 0.7, 8), f.slot(0), Transform3D.IDENTITY, n, false)


	func _build_phalanx(n: Node3D, k: int, long: float) -> void:
		if k < 2: _shaft(n, Vector3.ZERO, Vector3(0, 0, long), 1.45 - 0.15 * k, _bone())
		else:
			f.add(ball(2.0, 12), _bone(), Transform3D.IDENTITY, n)
			f.add(f.tube(1.7, 0.1, long, 8), _bone(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, long / 2) * S), n)


	# --- movimiento ----------------------------------------------------------------------------

	func _pose_hand(i: int, t: float, stay: float) -> void:
		var part: Dictionary = _hands[i]
		var s: float = part["side"]
		var out := land(t, 0.24 + i * 0.05, 0.40 + i * 0.05, 0.8) * stay
		var slam := smoothstep(0.46 + i * 0.04, 0.56 + i * 0.04, t)
		slam *= slam
		var drag := smoothstep(0.86, 1.10, t)
		var wrist := _by(s * lerpf(45, 45 - 4 * drag, slam), lerpf(12, 8, slam) + (3.0 if i == 0 else -4.0), lerpf(-52, lerpf(36, 11, slam), out) + (2.0 * sin(now * 9.0 + i * 2.0) * (1.0 - slam)))
		# De arañar el aire a caer sobre la carta: gira un cuarto de vuelta hacia ella.
		var flat := Basis(Vector3(0, 0, -s * _dn), Vector3.UP, Vector3(-s * _dn, 0, 0))
		if flat.determinant() < 0.0: flat.x = -flat.x
		var turn := Basis(Vector3.BACK, -s * _dn * (1.05 + 0.18 * sin(now * 5.0 + i)) * (1.0 - slam)) * flat * Basis(Vector3.RIGHT, 0.12 * slam)
		(part["hand"] as Node3D).transform = Transform3D(turn.scaled_local(Vector3.ONE * SIZE), wrist)
		var elbow := _by(s * lerpf(47, 74, slam), 16, lerpf(-90, lerpf(-34, -30, slam), out))
		(part["arm"] as Node3D).transform = Transform3D(_aimed(elbow, wrist).scaled_local(Vector3.ONE * SIZE), wrist)
		for key: String in ["hand", "arm"]: (part[key] as Node3D).visible = out > 0.02
		var curl := lerpf(0.22 + 0.16 * sin(now * 8.0 + i), 0.46, slam)
		for q: int in 5:
			var joints: Array = part["fingers"][q][0]
			joints[0].basis = Basis(Vector3.UP, part["fingers"][q][1]) * Basis(Vector3.RIGHT, curl * (0.4 if slam > 0.5 else 1.0) + 0.05 * q)
			for k in [1, 2]: joints[k].basis = Basis(Vector3.RIGHT, curl * (0.75 if k == 1 else 1.0))


	func pose(t: float) -> void:
		var left := _left()
		var alive := _alive()
		power(swell(t, 0.0, 0.2, 1.66, ENDS) * alive)
		_opening(t)
		tune(_veins, {"t": now, "shown": smoothstep(0.05, 0.46, t), "power": (1.0 - smoothstep(1.40, 1.75, t)) * alive})
		for q: Array in _cracks:
			var age := clampf((t - float(q[1])) / 1.5, 0.0, 1.0)
			q[0].visible = age > 0.0 and age < 1.0 and alive > 0.02
			tune(q[0], {"age": age, "open": 1.0 - pow(1.0 - clampf((t - float(q[1])) / 0.14, 0.0, 1.0), 2.0)})
		for q: Array in _rubble: tune(q[0], {"t": t - float(q[1])})
		var stay := (1.0 - smoothstep(1.34, 1.66, t)) * left
		for i in 2: _pose_hand(i, t, stay)
		# Calavera: sale rugiendo hacia la pantalla, muerde, arranca y se hunde.
		var out := land(t, 0.38, 0.58, 0.5) * stay
		var bite := smoothstep(0.60, 0.73, t)
		var snap := smoothstep(0.70, HIT, t)   # se cierra de golpe, ya encima
		if held:
			bite = minf(bite, 0.55)
			snap = 0.0
		var tear := smoothstep(0.90, 1.04, t)
		var side := bite * (1.0 - tear)
		var shake := sin(t * 58.0) * 0.14 * swell(t, HIT, 0.80, 0.90, 1.04) + sin(now * 7.0) * 0.05
		var here := _by(lerpf(0, 7, side) + 12 * shake, lerpf(lerpf(-58, -40, bite), -54, tear), lerpf(-58, lerpf(lerpf(26, 24, bite), 34, tear), out))
		# Ruge de cara a la pantalla; para morder ladea la cabeza, y se le ven las dos mandibulas.
		var look := Basis(Vector3.UP, (0.0 if _dn > 0.0 else PI) + shake + 0.10 * side) * Basis(Vector3.RIGHT, lerpf(-1.02, -0.30, side)) * Basis(Vector3.BACK, 0.12 * sin(t * 9.0) * (1.0 - bite) - 1.02 * side - 0.20 * tear)
		_skull.transform = Transform3D(look.scaled_local(Vector3.ONE * SIZE), here)
		_skull.visible = out > 0.02
		var gape := lerpf(0.66 * smoothstep(0.44, 0.58, t) + 0.20 * bite, 0.10, snap) + 0.12 * tear
		_jaw.transform = Transform3D(Basis(Vector3.RIGHT, gape), Vector3(0, -6, -3) * S)
		var foot := _by(0, -76, -46)
		var neck: Vector3 = _skull.transform * (Vector3(0, -10, -20) * S)
		for i in _spine.size():
			var u := (i + 0.5) / _spine.size()
			var bend := foot.lerp(neck, 0.5) + Vector3(0, 10, -22 * _dn) * S
			var p := foot.bezier_interpolate(bend, bend, neck, u)
			_spine[i].transform = Forge.span(p, foot.bezier_interpolate(bend, bend, neck, u + 0.05))
			_spine[i].position = p
			_spine[i].visible = out > 0.05
		_eyes.set_shader_parameter("power", (1.5 + 0.4 * sin(now * 13.0) + 0.8 * snap * (1.0 - tear)) * maxf(out, 0.2))
		var mouth: Vector3 = _skull.transform * (Vector3(0, -17, 15) * S)
		_halo.position = mouth
		Forge.dial(_halo, 0.26 * out * (1.0 - 0.6 * bite))
		_breath.position = mouth
		tune(_breath, {"t": now, "power": 0.30 * out})
		if _prey != null:
			var rotten := smoothstep(HIT + 0.02, 1.14, t)
			_prey.visible = struck and t < 1.66
			_skin.set_shader_parameter("sick", rotten)
			_skin.set_shader_parameter("gone", smoothstep(1.06, 1.62, t))
			_skin.set_shader_parameter("t", now)
			_flesh.set_shader_parameter("t", now)
			_chunk.visible = struck and out > 0.3
			_chunk.transform = Transform3D(Basis(Vector3.UP, 0.0), Forge.place(_ground.x + 2.0 * _dn, _ground.y - 27.0 * _dn, 1.2)).interpolate_with(Transform3D(look * Basis(Vector3.RIGHT, 0.25), mouth), smoothstep(HIT, 0.84, t))
		tune(_dust, {"t": t - 0.40})
		tune(_spark, {"t": t - HIT})
		tune(_spores, {"t": now, "on": swell(t, 0.86, 1.0, 1.4, 1.7) * alive})
		_shine.light_energy = 0.12 * swell(t, HIT - 0.04, HIT, 1.0, 1.4) * alive
		_white.light_energy = 0.55 * out
		_white.position = Vector3(_end.x - 0.4, 1.9, _end.z + 0.9 * _dn)


## Linterna de almas: suelta tres espectros que rodean la carta, le arrancan el alma y se la llevan.
class Lantern extends Base.Arm:
	const HIT := 0.78
	const ENDS := 2.05
	const BREAKS := 0.0
	## El alma de la carta: su dibujo hecho luz, que ondula al subir.
	const SOUL := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable;
uniform float t = 0.0;
uniform float power = 1.0;
uniform float pull = 0.0;
uniform vec3 tone : source_color;
void vertex() {
	float w = sin(UV.y * 9.0 - t * 11.0) * 0.5 + sin(UV.x * 7.0 + t * 8.0) * 0.3;
	VERTEX.y += w * 0.045;
	VERTEX.x *= 1.0 - 0.55 * pull * (1.0 - UV.y) * 1.2;
}
void fragment() {
	vec2 uv = UV + 0.02 * vec2(sin(UV.y * 22.0 - t * 10.0), 0.0);
	float grey = dot(texture(art, clamp(uv, 0.0, 1.0)).rgb, vec3(0.3, 0.59, 0.11));
	float n = noise(UV * vec2(5.0, 8.0) + vec2(0.0, t * 3.0));
	vec2 from = min(UV, 1.0 - UV) * vec2(50.0, 72.0);
	float rim = smoothstep(5.0, 0.0, min(from.x, from.y));
	float torn = smoothstep(0.0, 0.35, n + 0.6 - rim * 0.5);
	ALBEDO = (tone * (0.03 + 1.0 * pow(grey, 1.35)) + vec3(0.7, 1.0, 1.0) * (0.35 * grey * grey + 0.55 * rim)) * torn * power;
	ALPHA = 0.62 * torn * power;
}
"""
	var _lamp: Node3D
	var _doors := []
	var _flame := []
	var _chain := []
	var _ghosts := []                  # {node, trail, points}
	var _soul: MeshInstance3D
	var _husk: MeshInstance3D
	var _roll := 0.0
	var _leds: ShaderMaterial
	var _halo: MeshInstance3D
	var _boom: MeshInstance3D
	var _mist: MultiMeshInstance3D
	var _ash: MultiMeshInstance3D
	var _pull := []
	var _spark: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.22, 0.86, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.35), 1.6)
		_lamp = f.model(["k32 lantern"], _build_lamp, Transform3D.IDENTITY, null, [_leds])
		for i in 6: _doors.append(f.model(["k32 shutter"], _build_shutter, Transform3D.IDENTITY, _lamp, [_leds]))
		for i in 3:
			var fire := fireball(1.0, i * 2.1)
			fire.material_override = Base.Flow._tinted(fire.material_override, tone)
			_flame.append(fire)
		for i in 9: _chain.append(f.model(["k30 link"], func(n: Node3D) -> void: f.add(f.frame(Forge.octagon(3.0, 5.6, 2.2), Forge.octagon(1.4, 4.0, 1.4), -0.9, 0.9, 0.5), steel(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n), Transform3D.IDENTITY))
		for i in 3:
			var quad := QuadMesh.new()
			quad.size = Vector2(52, 104) * S
			var node := f.add(quad, f.paint(Base.GHOST, {"tone": tone, "seed": i * 4.0, "power": 0.0}), Transform3D.IDENTITY, null, false)
			node.custom_aabb = EVERYWHERE
			var points := _flight(i)
			_ghosts.append({"node": node, "trail": trail(points, 2.0, tone, 0.35), "points": points})
		for i in 4: _pull.append(bolt(Vector3.ZERO, Vector3.UP, 4.0, 1.5, tone.lerp(Color.WHITE, 0.4)))
		_halo = f.halo(Vector3.ZERO, 150, tone, 0.0)
		_boom = f.halo(_end + Vector3(0, 14, 0) * S, 170, tone, 0.0)
		_mist = smoke(56, _end + Vector3(0, 2, 0) * S, {"tone": Color(0.30, 0.58, 0.68), "ring": 38.0, "loops": true, "until": 99.0, "life": 0.9, "climb": 14.0, "drift": 24.0, "size": 34.0, "power": 0.0})
		_ash = _chunks(f.box(2.4, 2.0, 2.0, 0.4), 90, {"size": 0.7, "spin": 6.0, "deep": Color(0.10, 0.11, 0.13), "bright": Color(0.52, 0.56, 0.60)})
		_spark = sparks(120, _end + Vector3(0, 8, 0) * S, {"until": 0.2, "life": 0.7, "reach": 90.0, "fall": -20.0, "spread": 1.0, "tone": tone, "power": 1.5})


	func take(art: Texture2D, roll: float) -> void:
		_roll = roll
		var sheet_ := PlaneMesh.new()
		sheet_.size = Vector2(50, 72) * S
		sheet_.subdivide_width = 14
		sheet_.subdivide_depth = 22
		_soul = f.add(sheet_, f.paint(SOUL, {"art": art, "tone": tone}), Transform3D.IDENTITY, null, false)
		_husk = f.add(sheet_, f.paint(Base.BITTEN.replace("grey * vec3(0.62, 0.74, 0.34)", "grey * vec3(0.52, 0.56, 0.62)"), {"art": art, "tone": tone, "radius": 0.0, "from": Vector2(0, 0)}), Transform3D(Basis(Vector3.UP, -roll), Forge.place(_ground.x, _ground.y, 0.6)), null, false)


	## Camino de cada espectro: sale de la linterna, abre y da vuelta y media alrededor de la carta.
	func _flight(i: int) -> Array:
		var from := spot(0, -6, 54)
		var out := []
		var first := i * TAU / 3 + 1.0
		for k in 61:
			var u := k / 60.0
			var a := first + smoothstep(0.35, 1.0, u) * 5.4
			var r := lerpf(58, 40, smoothstep(0.5, 1.0, u))
			var round_ := _end + Vector3(cos(a) * r, 34 + 14 * sin(a * 2.0 + i), sin(a) * r) * S
			var side: float = [-56.0, 56.0, 6.0][i]
			var mid := from.lerp(_end, 0.45) + (Vector3(_way.y, 0, -_way.x) * side + Vector3(0, 46, 0)) * S
			var go := from.bezier_interpolate(from.lerp(mid, 0.7), mid, round_, clampf(u / 0.45, 0.0, 1.0))
			out.append(go if u < 0.45 else round_)
		return out


	func _build_lamp(n: Node3D) -> void:
		var iron := f.metal(Color(0.22, 0.24, 0.28), 0.42, 0.9, 0.9)
		var brass := f.metal(Color(0.62, 0.50, 0.30), 0.34, 0.8, 0.9)
		f.add(f.prism(Forge.ngon(19, 6), -27, -20, 2.4, true), iron, Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(14, 6), -31, -27, 1.0, true), brass, Transform3D.IDENTITY, n)
		f.add(f.tube(20, 8, 13, 6), iron, Transform3D(Basis(Vector3.UP, PI / 6), Vector3(0, 27, 0) * S), n)
		f.add(f.tube(21.5, 20, 3.4, 6), brass, Transform3D(Basis(Vector3.UP, PI / 6), Vector3(0, 20, 0) * S), n)
		f.add(f.tube(8, 4, 7, 12), brass, Transform3D(Basis.IDENTITY, Vector3(0, 37, 0) * S), n)
		f.add(f.ring(5.6, 1.5, 24), steel(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 45, 0) * S), n)
		for k in 6:
			var a := k * TAU / 6
			var out := Vector3(cos(a), 0, sin(a))
			f.rod((out * 17 + Vector3(0, -21, 0)) * S, (out * 17 + Vector3(0, 20, 0)) * S, 1.7, iron, n)
			f.add(f.tube(2.6, 0.2, 11, 8), brass, Transform3D(Forge.span(Vector3.ZERO, (out + Vector3(0, 0.7, 0)).normalized()).basis, (out * 23 + Vector3(0, 24, 0)) * S), n)
			f.add(f.box(1.0, 0.8, 9, 0.2), f.slot(0), Transform3D(Basis(Vector3.UP, -a + PI / 2) * Basis(Vector3.RIGHT, 0.82), (out * 14.6 + Vector3(0, 28.0, 0)) * S), n, false)


	## Cristal ahumado de una cara, con una reja en forma de calavera.
	func _build_shutter(n: Node3D) -> void:
		var iron := f.metal(Color(0.27, 0.29, 0.34), 0.40, 0.8, 0.9)
		for s: float in [-1.0, 1.0]:
			put(n, sheet([[s * 6.6, -40], [s * 8.4, -40], [s * 8.4, 0], [s * 6.6, 0]], 1.8, 0.4), iron, 0, 0, 0, UPRIGHT)
			put(n, sheet([[s * 1.2, -9], [s * 7.0, -4], [s * 7.0, -7], [s * 2.6, -11]], 1.6, 0.3), iron, 0, 0, 0, UPRIGHT)
			put(n, sheet([[s * 0.4, -25], [s * 7.0, -33], [s * 7.0, -36], [s * 0.4, -28]], 1.6, 0.3), iron, 0, 0, 0, UPRIGHT)
		put(n, sheet([[-0.7, -40], [0.7, -40], [0.7, 0], [-0.7, 0]], 1.6, 0.2), iron, 0, 0, 0, UPRIGHT)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.72, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.30, 0.5) * (1.0 - smoothstep(1.52, 1.82, t)) * left
		var open := smoothstep(0.26, 0.42, t) * (1.0 - smoothstep(1.28, 1.38, t))
		var here := spot(0, 0, lerpf(10, 52, up))
		var sway := 0.10 * sin(now * 4.0) + 0.16 * swell(t, 1.24, 1.30, 1.30, 1.5)
		_lamp.transform = Transform3D((Basis(Vector3.RIGHT, -0.92 * facing) * Basis(Vector3.BACK, sway) * Basis(Vector3.UP, 0.35 * sin(now * 1.3))).scaled_local(Vector3.ONE * maxf(1.12 * up, 0.01)), here)
		_lamp.visible = up > 0.02
		for i in 6:
			var a := i * TAU / 6 + PI / 6
			_doors[i].transform = Transform3D(Basis(Vector3.UP, PI / 2 - a), Vector3(cos(a) * 15.4, 19.5, sin(a) * 15.4) * S)
		for i in _chain.size():
			_chain[i].transform = Transform3D((_lamp.basis.orthonormalized() * Basis(Vector3.UP, i % 2 * PI / 2)).scaled_local(Vector3.ONE * maxf(up, 0.01)), _lamp.transform * (Vector3(0, 52 + i * 8.0, 0) * S))
			_chain[i].visible = up > 0.1 and i < 6
		var fed := smoothstep(1.26, 1.34, t)
		for i in 3:
			var a := now * 5.0 + i * TAU / 3
			_flame[i].visible = up > 0.1
			_flame[i].position = _lamp.transform * (Vector3(cos(a) * 3.0, -10 + 9 * i, sin(a) * 3.0) * S)
			_flame[i].scale = Vector3.ONE * (12.5 - 2.4 * i) * up * (0.85 + 0.25 * open + 0.4 * fed)
			(_flame[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.22 + 0.07 * i + 0.03 * sin(now * 9.0 + i))
		_halo.position = here
		Forge.dial(_halo, (0.16 + 0.12 * open + 0.4 * swell(t, 1.24, 1.32, 1.36, 1.6)) * up)
		var view := Basis(Vector3.RIGHT, -0.95 * facing)
		for i in 3:
			var one: Dictionary = _ghosts[i]
			var points: Array = one["points"]
			var u := smoothstep(0.32 + 0.03 * i, 0.98 + 0.02 * i, t)
			var k := u * (points.size() - 1)
			var a: int = mini(int(k), points.size() - 2)
			var p: Vector3 = points[a].lerp(points[a + 1], k - a)
			var way: Vector3 = (points[a + 1] - points[a]).normalized()
			# La cabeza por delante, girado siempre de cara a quien mira.
			var back := _lamp.position.lerp(p, 1.0 - smoothstep(1.04 + 0.03 * i, 1.28 + 0.02 * i, t))
			if t > 1.04 + 0.03 * i: way = way.slerp((_lamp.position - p).normalized(), smoothstep(1.04, 1.14, t)).normalized() if way.dot((_lamp.position - p).normalized()) > -0.99 else way
			var flat := view.inverse() * way
			var turn := atan2(-flat.x, flat.y)
			var node: MeshInstance3D = one["node"]
			var size := smoothstep(0.32 + 0.03 * i, 0.48, t) * (1.0 - 0.75 * smoothstep(1.12, 1.30, t))
			var body := view * Basis(Vector3.BACK, turn)
			node.transform = Transform3D(body.scaled_local(Vector3.ONE * maxf(size, 0.01) * 0.92), back - body.y * 30 * S * size)
			node.visible = size > 0.02 and t < 1.32
			tune(node, {"t": now, "power": 1.0 * swell(t, 0.32 + 0.03 * i, 0.44, 1.18, 1.30) * left, "bend": 0.5 * sin(now * 3.0 + i)})
			tune(one["trail"], {"head": u, "power": 0.5 * swell(t, 0.34, 0.44, 0.98, 1.16) * left})
		if _soul != null:
			var took := t - HIT if struck and not held else -1.0
			var rise := smoothstep(0.0, 0.26, took)
			var trip := smoothstep(0.24, 0.54, took)
			var p := Forge.place(_ground.x, _ground.y, 2.0 + 58.0 * rise).lerp(_lamp.position, trip) + Vector3(0, 20 * sin(trip * PI), 0) * S
			_soul.visible = took >= 0.0 and trip < 1.0
			_soul.transform = Transform3D(toward(0.45 * rise) * Basis(Vector3.UP, lerp_angle(-_roll, atan2(-_way.x, -_way.y) + PI, trip * 0.8)) * Basis.from_scale(Vector3(lerpf(1.0, 0.20, trip), 1, lerpf(1.0, 0.45, trip))), p)
			tune(_soul, {"t": now, "power": 1.15 * smoothstep(0.0, 0.08, took), "pull": trip})
			_husk.visible = took >= 0.0 and took < 0.95
			tune(_husk, {"t": now, "sick": smoothstep(0.0, 0.24, took), "gone": smoothstep(0.34, 0.92, took), "dim": f.shade()})
			tune(_ash, {"t": took - 0.40})
			for i in 4:
				var a := i * TAU / 4 + 0.7
				tune(_pull[i], {"a": Forge.place(_ground.x + cos(a) * 20, _ground.y + sin(a) * 30, 2) / S, "b": (p + _soul.basis * Vector3(cos(a) * 20, 0, sin(a) * 30) * S) / S, "t": now + i, "power": 1.1 * swell(took, 0.02, 0.08, 0.24, 0.34)})
		var fog := swell(t, 0.44, 0.70, 1.25, 1.6) * _alive() * (1.0 if _end.y <= 0.0 else 0.0)
		tune(_mist, {"t": now, "power": 0.24 * fog})
		Forge.dial(_boom, 0.24 * swell(t, HIT - 0.04, HIT + 0.04, 1.0, 1.3) * _alive())
		tune(_spark, {"t": t - HIT})
		_leds.set_shader_parameter("power", 0.8 + 0.9 * maxf(open, fed))
		_shine.light_energy = 0.24 * fog
		_white.light_energy = 1.1 * up


## Moto calavera: quema rueda sobre su carta, sale haciendo el caballito y pasa por encima del rival; deja
## una raya de fuego azul.
class Bike extends Base.Tool:
	const HIT := 0.74
	const ENDS := 1.95
	const BREAKS := 0.0
	var _frame_: Node3D
	var _wheels := []
	var _skull: Node3D
	var _leds: ShaderMaterial
	var _eyes: ShaderMaterial
	var _fires := []
	var _mane := []
	var _road: MeshInstance3D
	var _burnout: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _grind: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _wave: MeshInstance3D
	var _pyre := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.22, 0.60, 1.0)))
		_leds = f.lamp_paint(tone, 1.3)
		_eyes = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.0)
		_frame_ = f.model(["k33 bike"], _build_bike, Transform3D.IDENTITY, null, [_leds, _eyes])
		_skull = f.model(["k33 bike skull"], _build_skull, Transform3D.IDENTITY, _frame_, [_leds, _eyes])
		for i in 2: _wheels.append(f.model(["k33 wheel", i], _build_wheel.bind(i), Transform3D.IDENTITY, _frame_, [_leds]))
		for i in 14: _fires.append(_flame(i))
		for i in 8: _mane.append(_flame(30 + i))
		_pyre = _blaze(9, tone)
		var strip := PlaneMesh.new()
		strip.size = Vector2(34, _far * 1.62) * S
		_road = f.add(strip, f.paint(Base.SCORCH.replace("vec3(1.0, 0.75, 0.35)", "vec3(0.7, 0.9, 1.0)"), {"tone": tone}), Transform3D(_ahead(), _path(0.81, 1.8)), null, false)
		_burnout = smoke(60, Vector3.ZERO, {"tone": Color(0.42, 0.45, 0.52), "loops": true, "until": 99.0, "ring": 10.0, "life": 0.8, "climb": 26.0, "drift": 46.0, "size": 36.0, "power": 0.0})
		_dust = smoke(50, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.40, 0.44, 0.52), "ring": 30.0, "until": 0.16, "life": 0.8, "climb": 20.0, "drift": 60.0, "size": 36.0, "power": 0.28})
		_spark = sparks(110, _end + Vector3(0, 8, 0) * S, {"until": 0.10, "life": 0.55, "reach": 160.0, "spread": 0.8, "way": Vector3(_way.x, 0.6, _way.y), "tone": tone, "power": 1.0})
		_grind = sparks(70, Vector3.ZERO, {"loops": true, "until": 0.10, "life": 0.28, "reach": 80.0, "spread": 0.5, "way": Vector3(-_way.x, 0.45, -_way.y), "tone": Color(1.0, 0.75, 0.4), "power": 0.0})
		_bits = _chunks(f.box(5.4, 4.6, 4.6, 1.1), 60, {"size": 0.95, "spin": 9.0, "deep": Color(0.08, 0.09, 0.12), "bright": Color(0.50, 0.53, 0.60)})
		_halo = f.halo(_end + Vector3(0, 12, 0) * S, 170, tone, 0.0)
		_wave = f.add(f.ring(30, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false)


	func _flame(i: int) -> MeshInstance3D:
		var one := fireball(8, i * 1.9)
		one.material_override = Base.Flow._tinted(one.material_override, tone)
		return one


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(_way.y, _way.x) + PI / 2
		_slice(art, roll, [[a, -7.0], [a, 7.0], [a + 1.2, 0.0]])


	func _iron() -> ShaderMaterial: return f.metal(Color(0.15, 0.16, 0.20), 0.30, 0.6, 0.9)
	func _bone() -> ShaderMaterial: return f.metal(Color(0.50, 0.46, 0.37), 0.60, 1.0, 0.15)


	## Rueda con el eje en X; la de atras (1), mas ancha.
	func _build_wheel(n: Node3D, i: int) -> void:
		var stand := Basis(Vector3.BACK, PI / 2)
		var fat := 1.0 + 0.35 * i
		f.add(f.ring(13.5, 4.8, 44), rubber(), Transform3D(stand.scaled(Vector3(1.25 * fat, 1, 1)), Vector3.ZERO), n)
		for k in 22:   # tacos
			var a := k * TAU / 22
			f.add(f.box(9.0 * fat, 2.0, 2.4, 0.5), rubber(), Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a), sin(a)) * 18.0 * S), n)
		f.add(f.ring(9.4, 1.1, 36), chrome(), Transform3D(stand, Vector3.ZERO), n)
		for s: float in [-1.0, 1.0]: f.add(f.ring(11.0, 0.8, 36), f.slot(0), Transform3D(stand, Vector3(s * 4.6 * fat, 0, 0) * S), n, false)
		for k in 6:
			var a := k * TAU / 6
			f.rod(Vector3.ZERO, Vector3(0, cos(a), sin(a)) * 9.4 * S, 1.0, _bone(), n)
		f.add(f.tube(3.4, 3.4, 9 * fat, 16), steel(), Transform3D(stand, Vector3.ZERO), n)


	## La moto: el origen entre las ruedas, a la altura de los ejes; delante, +Z.
	func _build_bike(n: Node3D) -> void:
		f.add(loft([[-20, 5, 4, 3, 13], [-10, 7.6, 7, 4, 14], [4, 9.4, 9.0, 5, 15], [15, 7.4, 7.4, 5, 16], [22, 4, 4, 3, 16]], 22, 0.85), f.metal(Color(0.12, 0.24, 0.55), 0.26, 0.3, 0.92), Transform3D.IDENTITY, n)   # deposito
		f.add(f.prism(poly([[-1.0, -10], [1.0, -10], [2.2, 4], [0, 16], [-2.2, 4]]), 23.0, 24.4, 0.4, true), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(loft([[-40, 4.6, 3, 2, 17], [-32, 7.4, 3, 3, 13.5], [-20, 7.0, 2.6, 3, 12]]), rubber(), Transform3D.IDENTITY, n)   # asiento
		f.add(loft([[-46, 1, 1, 1, 21], [-40, 6.0, 3.4, 2, 17], [-30, 8.2, 3.6, 5, 12.5]]), _iron(), Transform3D(Basis.IDENTITY, Vector3(0, -2.4, 0) * S), n)
		f.add(f.box(14, 13, 24, 3), _iron(), Transform3D(Basis.IDENTITY, Vector3(0, 0, -2) * S), n)   # motor
		for s: float in [-1.0, 1.0]:
			for k in 2:   # cilindros en uve
				var way := Vector3(s * 0.72, 0.62, 0.34 * (1 - 2 * k)).normalized()
				for j in 4: f.add(f.tube(5.6, 5.6, 1.5, 16), chrome() if j % 2 == 0 else steel(), Transform3D(Forge.span(Vector3.ZERO, way).basis, (Vector3(s * 4, 3, 6 - k * 13) + way * (4 + j * 2.4)) * S), n)
			for k in 2:   # escapes abiertos
				var pts := []
				for j in 12:
					var u := j / 11.0
					pts.append(Vector3(s * (9 + 4.0 * smoothstep(0.0, 0.4, u) + k * 1.2), 2 - 5 * sin(u * 2.0) + 11 * u * u + k * 4.6, 4 - k * 9 - u * (50 - k * 6)) * S)
				f.add(Forge.hose(pts, 2.1, 12), chrome(), Transform3D.IDENTITY, n)
				f.add(f.tube(3.4, 2.1, 5, 14), chrome(), Transform3D(Basis(Vector3.RIGHT, 1.2), pts[11]), n)
				f.add(ball(2.0, 12), f.slot(1), Transform3D(Basis.IDENTITY, pts[11]), n, false)
			f.rod(Vector3(s * 6.6, 25, 17) * S, Vector3(s * 7.2, 0, 32) * S, 1.7, chrome(), n)   # horquilla
			f.rod(Vector3(s * 5, 2, -8) * S, Vector3(s * 7.6, 0, -31) * S, 2.2, steel(), n)
			f.rod(Vector3(s * 3, 26, 16) * S, Vector3(s * 15, 35, 12) * S, 1.3, chrome(), n)   # manillar
			f.rod(Vector3(s * 15, 35, 12) * S, Vector3(s * 23, 33, 3) * S, 1.5, rubber(), n)
			for k in 3: f.add(f.tube(1.6, 0.1, 9, 8), _bone(), Transform3D(Forge.span(Vector3.ZERO, Vector3(s, 0.35, -0.4)).basis, Vector3(s * (8 + k * 0.4), 12, -14 - k * 8) * S), n)   # costillas
		f.add(loft([[14, 7, 2.4, 1, 17.5], [26, 7.6, 2.4, 1, 20.4], [36, 6.4, 2, 1, 19.0], [44, 3.5, 1.4, 1, 14.5]]), _iron(), Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0) * S), n)   # guardabarros


	## Calavera del frente: la coronilla va a +Z (hacia donde corre) y la cara a +Y (hacia quien mira).
	func _build_skull(n: Node3D) -> void:
		var hollow := f.metal(Color(0.006, 0.008, 0.012), 1.0, 0.0, 0.0)
		f.add(loft([[-10.5, 4.0, 4.4, 3, 1], [-9.8, 5.0, 5.4, 3, 1], [-6.6, 5.4, 6.4, 4, 1], [-4.6, 8.0, 6.0, 5, 0.6], [-2.2, 10.2, 5.4, 6, 0.2], [0.6, 9.8, 5.6, 7, 0], [3.2, 9.4, 7.0, 8, 0], [5.0, 9.8, 8.4, 8, 0], [8.0, 11.2, 8.6, 9, 0], [12, 11.0, 7.6, 9, 0], [15.4, 8.4, 5.4, 7, 0], [17.4, 4.6, 2.8, 4, 0], [18.0, 1.0, 0.6, 1, 0]], 36, 0.9), _bone(), Transform3D.IDENTITY, n)
		f.add(loft([[-17.4, 3.4, 3.0, 2, 0.6], [-16.4, 5.2, 4.6, 3, 0.6], [-13.4, 6.4, 5.0, 4, 0.4], [-9, 8.2, 2.2, 4, -0.6], [-3, 9.4, 0.8, 4, -1.4]], 28, 0.8), _bone(), Transform3D.IDENTITY, n)   # mandibula
		f.add(loft([[-13.6, 4.8, 5.2, 2, 0.5], [-10.4, 4.8, 5.2, 2, 0.8]], 20, 0.9), hollow, Transform3D.IDENTITY, n)
		for k in 6:
			var x := (k - 2.5) * 1.62
			var deep := 5.9 - x * x * 0.10
			put(n, f.box(1.36, 1.5, 2.7, 0.35), _bone(), x, deep, -10.9)
			put(n, f.box(1.30, 1.4, 2.2, 0.35), _bone(), x, deep - 0.5, -13.5)
		for s: float in [-1.0, 1.0]:
			var tilt := Basis(Vector3.BACK, -s * 0.42) * Basis(Vector3.UP, s * 0.26)
			f.add(ball(1.0, 24), hollow, Transform3D(tilt * Basis.from_scale(Vector3(3.7, 2.0, 3.0)), Vector3(s * 4.7, 4.6, 0.7) * S), n)
			f.add(ball(1.0, 14), f.slot(1), Transform3D(Basis.IDENTITY, Vector3(s * 4.4, 6.1, 0.7) * S), n, false)
			f.add(f.prism(half([[0.3, -4.9], [1.7, -5.3], [1.3, -3.2], [0.3, -1.8]], s), 5.6, 6.9, 0.15, true), hollow, Transform3D.IDENTITY, n)   # nariz
			var old := Vector3(s * 8.6, 1.0, 9.0)
			for j in 11:   # cuerno, anillo a anillo
				var u := (j + 1) / 11.0
				var next := curve(Vector3(s * 8.6, 1.0, 9.0), Vector3(s * 19, 1.0, 7.0), Vector3(s * 23, 3.0, 17), Vector3(s * 16.5, 7.0, 29), u)
				var wide := lerpf(4.3, 0.25, pow(u, 0.9))
				var seg := Forge.span(old, next)
				f.add(f.tube(lerpf(4.3, 0.25, pow(j / 11.0, 0.9)), wide * 0.94, old.distance_to(next) * 1.12, 18), _iron(), Transform3D(seg.basis.orthonormalized(), (old + next) * 0.5 * S), n)
				old = next


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.22, 0.3) * left
		var run := pow(clampf((t - 0.50) / (HIT - 0.50), 0.0, 1.0), 1.7)
		var past := 0.0 if held else 1.0 - pow(1.0 - clampf((t - HIT) / 0.40, 0.0, 1.0), 2.2)
		var u := lerpf(0.0, 0.94, run) + 0.62 * past - 0.10 * swell(t, 0.28, 0.44, 0.48, 0.56)
		var gone := smoothstep(1.16, 1.42, t)
		var drift := 0.9 * smoothstep(HIT + 0.10, HIT + 0.40, t) * (0.0 if held else 1.0) * (1.0 if _way.x < 0.0 else -1.0)
		var wheelie := -0.42 * swell(t, 0.48, 0.58, 0.64, 0.75) + 0.10 * swell(t, HIT, HIT + 0.04, HIT + 0.06, HIT + 0.16)
		var hop := 13.0 * swell(t, HIT - 0.02, HIT + 0.05, HIT + 0.07, HIT + 0.20)
		var shake := 0.9 * sin(now * 88.0) * swell(t, 0.16, 0.26, 0.48, 0.54)
		# Tumbada hacia quien mira: se ve el costado, no solo el lomo.
		var lean := 1.02
		var heading := _ahead() * Basis(Vector3.UP, drift + 0.10 * sin(now * 21.0) * swell(t, 0.18, 0.28, 0.46, 0.52))
		var seen := 1.0 if _ahead().x.z * facing > 0.0 else -1.0
		var roll := Basis(Vector3.BACK, lean * seen)
		var foot := _path(u, 0) + Vector3(0, hop + shake, 0) * S
		if held: foot.y += _end.y * run
		var size := 1.18 * maxf(up * (1.0 - gone), 0.01)
		var body := heading * roll
		var rear := heading * Vector3(0, 0, -30) * size * S
		var tip := Basis(heading.x, wheelie)
		_frame_.transform = Transform3D((tip * body).scaled_local(Vector3.ONE * size), foot + rear + tip * (-rear + body * Vector3(0, 14, 0) * size * S) + Vector3(0, 12, 0) * S + Vector3(0, -22.0 * (1.0 - up), 0) * S)
		_frame_.visible = up * (1.0 - gone) > 0.03
		# La calavera no se tumba con la moto: siempre da la cara a quien mira.
		var crown := (heading.z + Vector3.UP * 0.10).normalized()
		var side := Vector3.UP.cross(crown).normalized()
		var face := Basis(side, crown.cross(side), crown) * Basis(Vector3.RIGHT, 0.05 * sin(now * 40.0))
		_skull.transform = _frame_.transform.affine_inverse() * Transform3D(face.scaled_local(Vector3.ONE * size * 1.06), _frame_.transform * (Vector3(0, 31, 20) * S))
		var spin := now * 34.0
		_wheels[0].transform = Transform3D(Basis(Vector3.RIGHT, spin * (0.3 + run)), Vector3(0, 0, 33) * S)
		_wheels[1].transform = Transform3D(Basis(Vector3.RIGHT, spin * 1.4), Vector3(0, 0, -31) * S)
		var hub_: Transform3D = _frame_.transform
		var heat := swell(t, 0.18, 0.34, 1.05, 1.3) * left
		for i in 14:   # fuego: rueda trasera y escapes
			var k := fposmod(now * 2.6 + i / 14.0, 1.0)
			var from: Vector3 = hub_ * (Vector3([-13, 13, 0][i % 3], [10, 10, -4][i % 3], [-46, -46, -42][i % 3]) * S)
			_fires[i].position = from + (heading * Vector3(sin(i * 2.2) * 7 * k, 10 * k, -46.0 * k) + Vector3(0, 10 * k, 0)) * S
			_fires[i].scale = Vector3.ONE * lerpf(6.5, 10.5, sin(k * PI)) * maxf(heat * (1.0 - k * 0.75), 0.01)
			_fires[i].visible = heat > 0.05
			tune(_fires[i], {"age": 0.22 + 0.52 * k})
		for i in 8:   # llama de la calavera
			var k := fposmod(now * 2.9 + i / 8.0, 1.0)
			var wing := 1.0 if i % 2 == 0 else -1.0
			var from: Vector3 = hub_ * (Vector3(0, 31, 20) * S) + (side * wing * 9.0 + crown * 6.0 - Vector3.UP * 11.0) * size * S   # por detras: no tapa la cara
			_mane[i].position = from + (side * wing * 7.0 * sin(k * PI * 0.8) - crown * 34.0 * k) * S
			_mane[i].scale = Vector3.ONE * lerpf(5.5, 7.5, sin(k * PI)) * maxf(heat * (1.0 - k * 0.8), 0.01)
			_mane[i].visible = heat > 0.05
			tune(_mane[i], {"age": 0.26 + 0.50 * k})
		tune(_road, {"head": clampf(u / 1.62, 0.0, 1.0) if t > 0.50 else 0.0, "cool": smoothstep(1.0, 1.5, t), "t": now})
		_road.visible = t > 0.50 and left > 0.05 and _end.y <= 0.0
		_burnout.position = foot + rear * 1.1 + Vector3(0, 3, 0) * S
		tune(_burnout, {"t": now, "power": 0.52 * maxf(swell(t, 0.12, 0.24, 0.52, 0.72), swell(t, HIT + 0.12, HIT + 0.22, HIT + 0.42, HIT + 0.6)) * left})
		_grind.position = foot + rear + Vector3(0, 2, 0) * S
		tune(_grind, {"t": now, "power": 0.9 * maxf(swell(t, 0.16, 0.26, 0.50, 0.60), swell(t, HIT + 0.12, HIT + 0.2, HIT + 0.36, HIT + 0.46)) * left})
		tune(_dust, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		tune(_bits, {"t": t - HIT})
		_ripple(_wave, (t - HIT) / 0.36, 0.6, 2.3, 1.4)
		_pose_blaze(_pyre, _end, t - HIT, 22, 40, 14, 0.02, 0.60)
		Forge.dial(_halo, 0.16 * swell(t, HIT - 0.01, HIT + 0.03, HIT + 0.1, HIT + 0.4) * _alive())
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 48.0, 50.0)
		_shine.light_energy = 0.16 * swell(t, HIT, HIT + 0.03, 1.0, 1.4) * _alive()
		_white.light_energy = 1.35 * up * (1.0 - gone)

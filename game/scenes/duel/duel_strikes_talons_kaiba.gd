extends RefCounted
## Ataques exclusivos de Kaiba (Pen de Kaiba, K39), diseños propios: la rapaz de hierro y el brazo de roca con mandoble.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Relics := preload("res://scenes/duel/duel_strikes_relics_kaiba.gd")
const Rocks := preload("res://scenes/duel/duel_strikes_rocks_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Garras y pico: tres cadenas de placas de hierro salen de la carta; dos garras sujetan la del rival y un pico curvo la muerde.
class Raptor extends Relics.Rite:
	const HIT := 0.90
	const ENDS := 2.1
	const BREAKS := 0.12
	const LINKS := 13
	var _head: Node3D
	var _jaw: Node3D
	var _claws := []                      # [nudo, dedos, lado]
	var _chains := []
	var _well: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.16, 0.30)))
		_ready_(Color(0.28, 0.20, 0.22))
		_head = _mould("raptor head", _build_head)
		_jaw = _mould("raptor jaw", _build_jaw, _head)
		for s: float in [-1.0, 1.0]:
			var palm := _mould("raptor palm", _build_palm)
			var fingers := []
			for k in 4: fingers.append(_mould("raptor finger", _build_finger, palm))
			_claws.append([palm, fingers, s])
		for k in 3:
			var chain := []
			for i in LINKS: chain.append(_mould("raptor link", _build_link))
			_chains.append(chain)
		_well = _floor(Vector2(92, 104), Base.POOL, {"tone": tone}, 2.0)
		_well.position = spot(0, 0, 2)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.5, 0.0], [1.57, 3.0], [2.6, 0.0]])


	func _iron() -> ShaderMaterial: return f.metal(Color(0.15, 0.15, 0.17), 0.42, 0.8, 0.75)
	func _copper() -> ShaderMaterial: return f.metal(Color(0.72, 0.36, 0.20), 0.30, 0.5, 0.9)


	## Cabeza de rapaz: la nuca en el origen, el pico hacia +Z y su gancho hacia abajo.
	func _build_head(n: Node3D) -> void:
		f.add(loft([[-16, 6, 6, 5], [-6, 13, 12, 8], [6, 14, 12, 5], [16, 11.5, 9.5, 3], [20, 10, 8.4, 2.6]], 28), _iron(), Transform3D.IDENTITY, n)
		f.add(loft([[17, 10.4, 9.0, 3.0], [28, 8.6, 8.4, 3.4, 0.4], [38, 6.4, 7.4, 4.0, -1.6], [46, 4.2, 6.0, 4.4, -6.0], [51, 2.4, 4.4, 4.4, -12.0], [53, 0.5, 1.4, 3.4, -19.0]], 28), _copper(), Transform3D.IDENTITY, n)
		for k in 7:   # penacho de cuchillas
			var a := (k - 3) * 0.34
			f.add(f.prism(poly([[-3.4, 4], [3.4, 4], [2.4, -12], [0, -26 + absf(k - 3) * 3], [-2.4, -12]]), -0.9, 0.9, 0.7, true), _iron() if k % 2 == 0 else _copper(), Transform3D(Basis(Vector3.BACK, -a) * Basis(Vector3.RIGHT, 0.30), Vector3(sin(a) * 12, cos(a) * 11.0, -5) * S), n)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(half([[4, 16], [15, 10], [16, -3], [10, -4], [9, 6]], s), 7.0, 9.6, 1.0, true), _copper(), Transform3D(Basis(Vector3.BACK, -s * 0.36), Vector3(0, 0.6, 0) * S), n)
			f.add(ball(1.9, 18), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(s * 11.6, 5.4, 9.6) * S), n, false)


	func _build_jaw(n: Node3D) -> void:
		f.add(loft([[-4, 9, 2, 4.4], [10, 9.4, 1.6, 4.2], [24, 6.6, 1.4, 3.2], [36, 3.0, 1.0, 1.8], [41, 0.6, 0.5, 0.5]], 24), _copper(), Transform3D.IDENTITY, n)


	func _build_palm(n: Node3D) -> void:
		f.add(loft([[-12, 6, 6, 6], [-3, 9, 7, 7], [6, 10, 6, 6], [11, 6, 4, 4]], 22), _iron(), Transform3D.IDENTITY, n)
		f.add(f.ring(8.0, 1.6, 30), _copper(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -7) * S), n)


	## Dedo a lo largo de +Z que se curva hacia -Y y acaba en uña.
	func _build_finger(n: Node3D) -> void:
		f.add(loft([[-2, 3.4, 3.4, 3.4], [6, 3.8, 3.6, 3.2, 1.4], [14, 3.0, 3.0, 2.8, 1.6]], 16), _iron(), Transform3D.IDENTITY, n)
		f.add(ball(3.8, 16), _copper(), Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 15) * S), n)
		f.add(loft([[14, 2.8, 2.8, 2.6, 1.2], [21, 2.6, 2.6, 2.6, -1.0], [27, 1.9, 2.2, 2.4, -5.4], [31, 1.0, 1.6, 2.4, -11.0], [32.5, 0.2, 0.6, 1.8, -16.0]], 16), chrome(), Transform3D.IDENTITY, n)


	func _build_link(n: Node3D) -> void:
		f.add(loft([[-9, 6.4, 6.4, 6.4], [-6, 8.6, 8.6, 8.6], [5, 7.0, 7.0, 7.0], [9, 5.0, 5.0, 5.0]], 20), _iron(), Transform3D.IDENTITY, n)
		f.add(f.ring(8.6, 0.9, 28), _copper(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -6) * S), n)
		f.add(f.prism(poly([[-2.6, 5], [2.6, 5], [0, -11]]), -0.8, 0.8, 0.6, true), _copper(), Transform3D(Basis(Vector3.RIGHT, 0.34), Vector3(0, 9, -3) * S), n)


	## Cadena de placas en curva, de `a` a `d`; se separan si el rival esta lejos.
	func _hang(chain: Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, size: float, on: bool) -> void:
		for i in LINKS:
			var p := curve(a, b, c, d, (i + 0.4) / LINKS)
			var q := curve(a, b, c, d, (i + 1.4) / LINKS) if i < LINKS - 1 else d + (d - c).normalized() * 0.05
			var gap := clampf(p.distance_to(q) / (15.0 * S * size), 0.6, 1.7)
			chain[i].visible = on and p.y > -0.02
			chain[i].transform = Transform3D(look(q - p).scaled_local(Vector3(size, size, size * gap)), p)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var out := smoothstep(0.06, 0.34, t)
		var back := smoothstep(1.28, 1.66, t)
		var way := _way3()
		var side := _side3()
		var root := spot(0, 0, -16)
		var on := t > 0.05 and t < 1.66 and left > 0.05
		var home := spot(0, 0, lerpf(-40, 74, out)) + way * 18 * S
		# Las garras saltan primero y clavan los bordes de la carta.
		var grab := pow(clampf((t - 0.38) / 0.20, 0.0, 1.0), 1.8)
		var shut := smoothstep(0.55, 0.64, t) * (1.0 - smoothstep(0.26, 0.40, b))
		for one: Array in _claws:
			var s: float = one[2]
			var rest := spot(0, 0, lerpf(-40, 58, smoothstep(0.10, 0.38, t))) + (side * s * 46 + way * 22) * S
			var hold := _end + (side * s * 50 - way * 24 + Vector3(0, 17, 0)) * S
			var p := rest.lerp(hold, grab) + Vector3(0, 60.0 * sin(grab * PI), 0) * S
			p = p.lerp(root, back)
			var inward := (-side * s * 0.62 + way * 0.80 + Vector3(0, -0.10, 0)).normalized()
			var face_ := look((way * 0.9 + side * s * 0.2 + Vector3(0, 0.1, 0)).normalized()).slerp(look(inward), grab)
			one[0].visible = on and p.y > -0.02
			one[0].transform = Transform3D((face_ * Basis(Vector3.BACK, s * 0.75 * grab)).scaled_local(Vector3.ONE * 1.42), p)
			for k in 4:
				var fan: float = [-0.52, 0.0, 0.52, 1.9 * s][k]
				var curl := lerpf(-0.55, -0.02, shut) if k < 3 else 0.1
				one[1][k].transform = Transform3D((Basis(Vector3.UP, fan) * Basis(Vector3.RIGHT, curl)).scaled_local(Vector3.ONE * (1.0 if k < 3 else 0.72)), Vector3(sin(fan) * 7, 0, 9 * cos(fan)) * S)
			_hang(_chains[0 if s < 0 else 1], root + side * s * 12 * S, root + (Vector3(0, 70, 0) + side * s * 34) * S, p - face_.z * 44 * S + Vector3(0, 30, 0) * S, p - face_.z * 16 * S, 0.84, on)
		# El pico coge altura con la boca abierta, cae, muerde y tira hacia arriba.
		var poise := smoothstep(0.52, 0.74, t)
		var bite := pow(clampf((t - 0.76) / (HIT - 0.76), 0.0, 1.0), 2.0)
		var rip := smoothstep(0.06, 0.30, b)
		var above := _end - way * 58 * S + Vector3(0, 104, 0) * S
		var on_card := _end - way * 40 * S + Vector3(0, 25, 0) * S
		var h := home.lerp(above, poise).lerp(on_card, bite) + (Vector3(0, 52, 0) - way * 26) * rip * S
		h = h.lerp(root, back)
		var pitch := lerpf(lerpf(-0.10, 0.34, poise), 0.46, bite) - 0.62 * rip
		var turn := _ahead() * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, (0.92 * poise * (1.0 - back) + 0.16 * sin(b * 26.0) * swell(b, 0.04, 0.10, 0.22, 0.36)) * (1.0 if _way.x <= 0.0 else -1.0))
		_head.visible = on and h.y > -0.02
		_head.transform = Transform3D(turn.scaled_local(Vector3.ONE * 1.34), h)
		var gape := swell(t, 0.46, 0.70, 0.82, HIT + 0.01) * 0.86 + 0.05
		_jaw.transform = Transform3D(Basis(Vector3.RIGHT, gape), Vector3(0, -5.0, 6) * S)
		_hang(_chains[2], root, root + Vector3(0, 90, 0) * S - way * 14 * S, h - turn.z * 66 * S + Vector3(0, 24, 0) * S, h - turn.z * 15 * S, 1.14, on)
		tune(_well, {"t": now, "open": swell(t, 0.02, 0.20, 1.40, 1.72), "power": 0.6 * swell(t, 0.02, 0.16, 1.40, 1.72) * left})
		_white.light_energy = 1.7 * out * left
		_blast(b, 58.0, 48.0, 0.12)


## Brazo de roca con espada: el del puño de golem, sin runas, empuña un mandoble y lo descarga sobre la carta.
class Blade extends Rocks.Fist:
	const GRIP := Vector3(0, -4, 38)
	var _sword: Node3D
	var _slash: MeshInstance3D
	var _cut: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, {"tone": dress.get("tone", Color(1.0, 0.72, 0.34))})
		_leds.set_shader_parameter("tone", Color(0.55, 0.53, 0.50))
		_sword = f.model(["k39", "greatsword"], _build_sword, Transform3D.IDENTITY, null, [_leds])
		var points := []
		for i in 25: points.append(_tip_at(lerpf(0.62, HIT, i / 24.0)))
		_slash = trail(points, 6.0, tone.lerp(Color.WHITE, 0.5), 0.6)
		_cut = laser(2.2, tone.lerp(Color.WHITE, 0.5))


	func take(art: Texture2D, roll: float) -> void:
		var along := atan2(_way.y, _way.x) + roll
		_slice(art, roll, [[along, 0.0], [along + 1.2, 8.0], [along - 1.2, -8.0]])


	func _mark() -> String: return "k39 stone arm"


	## Este brazo va sin runas.
	func _rune(_n: Node3D, _at: Vector3, _size: float, _kind: int, _turn := Basis.IDENTITY) -> void: pass


	## Mandoble: la hoja a lo largo de +Z desde el puño, el filo en X.
	func _build_sword(n: Node3D) -> void:
		var edge := f.metal(Color(0.46, 0.49, 0.54), 0.58, 0.70, 0.40)
		var gold := f.metal(Color(0.62, 0.42, 0.20), 0.34, 0.6, 0.85)
		f.add(loft([[18, 9.0, 3.2, 3.2], [30, 12.0, 3.4, 3.4], [74, 10.4, 3.0, 3.0], [100, 13.4, 2.8, 2.8], [116, 8.0, 2.0, 2.0], [128, 0.4, 0.4, 0.4]], 24, 1.9), edge, Transform3D.IDENTITY, n)
		f.add(loft([[20, 2.4, 3.9, 3.9], [78, 1.6, 3.5, 3.5], [96, 0.4, 2.8, 2.8]], 12), gold, Transform3D.IDENTITY, n)
		_block(n, 23, 5.4, 6.4, 61, Vector3(0, 0, 14), Basis.IDENTITY, 1)
		for s: float in [-1.0, 1.0]: _block(n, 5, 6.4, 8, 62, Vector3(s * 22, 0, 17), Basis(Vector3.UP, s * 0.3), 2)
		f.add(loft([[-22, 3.0, 3.0, 3.0], [12, 3.4, 3.4, 3.4]], 14), dark(), Transform3D.IDENTITY, n)
		_block(n, 6.4, 6.4, 6.0, 63, Vector3(0, 0, -25), Basis(Vector3.UP, 0.5), 2)


	## [empuñadura, direccion de la hoja, direccion del filo] en `t`.
	func _hold(t: float) -> Array:
		var out := smoothstep(0.08, 0.38, t)
		var wind := smoothstep(0.36, 0.60, t)
		var drop := pow(clampf((t - 0.62) / (HIT - 0.62), 0.0, 1.0), 2.0)
		var away := smoothstep(1.04, 1.30, t)
		var grip := spot(0, 0, lerpf(-90, 82, out)) + _way3() * 34 * S
		var hit := _end - _way3() * 82 * S + Vector3(0, 13, 0) * S
		grip = grip.lerp(_path(0.40, 128), wind).lerp(hit, drop) + Vector3(0, 40, 0) * away * S
		if t > 1.24: grip = grip.lerp(spot(0, 0, -90), smoothstep(1.24, 1.60, t))
		var g := lerpf(lerpf(0.30, -0.62, wind), PI / 2 + 0.05, drop) - 0.7 * away
		var d := Vector3.UP * cos(g) + _way3() * sin(g)
		return [grip, d, _way3() * cos(g) - Vector3.UP * sin(g)]


	func _tip_at(t: float) -> Vector3:
		var q := _hold(t)
		return q[0] + q[1] * 122 * S


	func pose(t: float) -> void:
		super(t)
		_leds.set_shader_parameter("power", 0.30)
		_shine.light_energy = 0.0
		var left := _left()
		var out := smoothstep(0.08, 0.38, t) * (1.0 - smoothstep(1.24, 1.60, t))
		var q := _hold(t)
		var d: Vector3 = q[1]
		var e: Vector3 = q[2]
		var on := (left if t < HIT else _alive()) > 0.05 and out > 0.02
		_sword.visible = on
		_sword.transform = Transform3D((Basis(e, d.cross(e), d) * Basis(Vector3.BACK, 0.95 * (1.0 if _way.x <= 0.0 else -1.0))).scaled_local(Vector3(1.55, 1.3, 1.12)), q[0])
		var hand := Basis(-d, d.cross(e), e)
		var wrist: Vector3 = q[0] - hand * GRIP * 0.96 * S
		_hand.transform = Transform3D(hand.scaled_local(Vector3.ONE * 0.96), wrist)
		# Codo por dos circulos, como en el puño, pero hacia la nueva muñeca.
		var root := spot(0, 0, lerpf(-90, -14, out)) - _way3() * 8.0 * S
		var a: float = LONG[0] * S
		var b: float = LONG[1] * S
		var way := wrist - root
		var far_ := clampf(way.length(), 0.3, a + b - 0.01)
		var x := (a * a - b * b + far_ * far_) / (2.0 * far_)
		var bend := Vector3.UP + _side3() * 0.8 * (1.0 if _way.x < 0.0 else -1.0)
		bend = (bend - way.normalized() * bend.dot(way.normalized())).normalized()
		var elbow := root + way.normalized() * x + bend * sqrt(maxf(a * a - x * x, 0.0))
		_bone_at(_upper, root, elbow, 82.0, 0.84)
		_bone_at(_fore, elbow, wrist, 88.0, 0.84)
		_elbow.position = elbow
		for one in _orbs: one.visible = false
		_white.light_energy = 0.62 * out
		tune(_slash, {"head": clampf((t - 0.62) / (HIT - 0.62), 0.0, 1.0) + 1.4 * maxf(t - HIT, 0.0), "power": 0.8 * swell(t, 0.64, 0.70, HIT + 0.02, HIT + 0.22) * _alive()})
		stretch(_cut, _end - _way3() * 52 * S + Vector3(0, 3, 0) * S, _end + _way3() * 58 * S + Vector3(0, 3, 0) * S)
		Forge.dial(_cut, 0.5 * swell(t, HIT - 0.01, HIT + 0.02, HIT + 0.10, HIT + 0.34) * _alive())

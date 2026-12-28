extends RefCounted
## Campeones de Kaiba (Pen K34): robot de asalto y señor del volcan.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El mecha: se ensambla pieza a pieza, vuelca los dos cañones sobre los hombros y funde la carta con un rayo doble.
class Mecha extends Body.Champion:
	const HIT := 0.84
	const ENDS := 2.1
	const BREAKS := 0.0
	const MELTS := 0.24
	var _bits := []                    # [nudo, sitio, de donde llega, cuando]
	var _guns := []
	var _beams := []
	var _muzzle := []
	var _merge: MeshInstance3D
	var _molten: MeshInstance3D
	var _jets := []
	var _drink := []
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _slag: MultiMeshInstance3D
	var _burn: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.18, 0.80, 1.0)))
		_summon(dress, 0.94, Color(0.55, 0.95, 1.0), {}, Color(0.26, 0.32, 0.38))
		_lit = 1.35
		_body = f.hub()
		_bits.append([_part(["mecha torso"], _build_torso, _body), Vector3.ZERO, Vector3(0, -60, 0), 0.04])
		_bits.append([_part(["mecha head"], _build_head, _body), Vector3(0, 91, 1), Vector3(0, 60, 20), 0.24])
		for s: float in [-1.0, 1.0]:
			_bits.append([_part(["mecha leg", s], _build_leg.bind(s), _body), Vector3(s * 8.6, 43, 0), Vector3(s * 50, -30, 10), 0.10])
			_bits.append([_part(["mecha shoulder", s], _build_shoulder.bind(s), _body), Vector3(s * 23, 78, 0), Vector3(s * 60, 24, 10), 0.18])
			_guns.append([_part(["mecha gun"], _build_gun, _body), s])
			_beams.append([laser(8.0, tone), laser(2.4, Color(0.75, 0.97, 1.0))])
			_muzzle.append(f.halo(Vector3.ZERO, 84, tone, 0.0))
			_drink.append(cubes(GATHER, 60, shades(tone), {"on": 0.0}, spot(0, 0, 60)))
		_give_arms("mecha", _build_arm, _build_cuff, _build_palm)
		_merge = f.halo(_end + Vector3(0, 10, 0) * S, 150, tone, 0.0)
		_molten = f.add(ball(1.0, 40), f.paint(ORB, {"tone": tone, "heat": 1.6}), Transform3D.IDENTITY, null, false)
		for i in 2: _jets.append(f.add(f.ring(24, 1.2), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))
		_slag = _chunks(ball(2.2, 8), 80, {"size": 1.1, "deep": Color(0.05, 0.55, 0.85), "bright": Color(0.9, 1.0, 1.0)})
		_burn = _floor(Vector2(180, 180), Base.CRACKS, {"tone": tone})


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})
		_slice(art, roll, [[0.0, 4.0], [1.0, -6.0], [2.1, 8.0]])


	func _white_() -> ShaderMaterial: return f.metal(Color(0.62, 0.67, 0.74), 0.30, 0.45, 0.70)
	func _blue() -> ShaderMaterial: return f.metal(Color(0.05, 0.13, 0.36), 0.26, 0.4, 0.88)
	func _gun() -> ShaderMaterial: return f.metal(Color(0.12, 0.13, 0.16), 0.32, 0.6, 0.88)
	func _warn() -> ShaderMaterial: return f.metal(Color(0.88, 0.42, 0.06), 0.34, 0.3, 0.70)


	func _armor(n: Node3D, points: Array, thick: float, skin: Material, place: Vector3, tilt := Basis.IDENTITY, bevel := 1.4) -> void:
		_plate(n, points, thick, skin, place, tilt, bevel)


	func _build_torso(n: Node3D) -> void:
		# Armazon, cintura de pistones y cadera.
		_turn(n, [[40, 8, 6, 7], [48, 7, 5.4, 6], [56, 6.4, 5, 5.6], [64, 9, 7, 8], [84, 8, 7, 6]], _gun(), Transform3D.IDENTITY, 24, 0.7)
		for s: float in [-1.0, 1.0]:
			for k in 2: f.rod(Vector3(s * (5 + k * 3), 44, 4 - k * 5) * S, Vector3(s * (7 + k * 3), 63, 5 - k * 5) * S, 1.3, chrome(), n)
			_armor(n, _both([[1.0, 5], [10, 6], [12.4, 0], [8, -11], [3, -9]], s), 6, _white_(), Vector3(0, 46, 3.4), Basis(Vector3.UP, s * 0.22))
			_armor(n, _both([[2.6, 3], [8.4, 4], [9.4, -0.6], [6, -7]], s), 1.4, _blue(), Vector3(0, 46, 9.4), Basis(Vector3.UP, s * 0.22), 0.5)
			# Pecho en dos hojas, toma de aire y luces.
			_armor(n, _both([[0.8, 13], [15, 15], [21, 7], [18, -7], [7, -14], [0.8, -10]], s), 10, _white_(), Vector3(0, 74, 1.4), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.10), 2.2)
			_armor(n, _both([[7.6, 10], [15, 10.6], [18, 5.4], [15.4, -2.6], [8.4, -0.6]], s), 3, _blue(), Vector3(0, 74, 11.0), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.10), 1.0)
			for k in 4: _plate(n, _both([[9.0, 0.6], [15.4 - k * 0.3, 0.9], [15.4 - k * 0.3, -0.5], [9.0, -0.7]], s), 1.0, f.slot(0) if k % 2 == 1 else _gun(), Vector3(0, 82 - k * 2.4, 13.6), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.10), 0.1, false)
			_armor(n, _both([[3, 4], [8, 1], [6, -9], [1, -12], [1, -2]], s), 4.4, _gun(), Vector3(0, 62, 7.6), Basis(Vector3.UP, s * 0.16), 1.0)
			_armor(n, _both([[1, 0.8], [6, 2.6], [6, 1.2], [1, -0.8]], s), 1.0, _warn(), Vector3(0, 60, 12.0), Basis(Vector3.UP, s * 0.16), 0.2)
			# Mochila con aletas y toberas.
			_armor(n, _both([[4, 8], [16, 12], [17, -8], [6, -14]], s), 9, _gun(), Vector3(0, 78, -17), Basis.IDENTITY, 2.0)
			_armor(n, _both([[0, 0], [7, 4], [34, 34], [30, 20], [10, -8]], s), 1.8, _blue(), Vector3(s * 12, 80, -14), Basis.IDENTITY, 0.6)
			_armor(n, _both([[0, 0], [8, 0], [36, 12], [31, 2], [8, -10]], s), 1.8, _white_(), Vector3(s * 12, 74, -15), Basis.IDENTITY, 0.6)
			_plate(n, _both([[9, 5.4], [32, 29], [30.6, 25.4], [10, 2.6]], s), 2.4, f.slot(0), Vector3(s * 12, 80, -14.2), Basis.IDENTITY, 0.05, false)
		# Por detras: tapa de la mochila, rejillas encendidas, dos toberas grandes y faldon.
		var back := _rear(n)
		_armor(back, [[-3.4, 14], [3.4, 14], [4.4, 2], [2.6, -14], [-2.6, -14], [-4.4, 2]], 5, _white_(), Vector3(0, 76, 14.4), Basis.IDENTITY, 1.4)
		_armor(back, [[-1.6, 10], [1.6, 10], [2.2, 1], [1.2, -10], [-1.2, -10], [-2.2, 1]], 1.4, _blue(), Vector3(0, 76, 19.2), Basis.IDENTITY, 0.4)
		_plate(back, [[-0.8, 2.6], [0.8, 2.6], [0.8, -2.6], [-0.8, -2.6]], 0.8, f.slot(1), Vector3(0, 78, 20.4), Basis.IDENTITY, 0.05, false)
		for s: float in [-1.0, 1.0]:
			_armor(back, _both([[5.6, 8], [14.6, 10.6], [15.2, 0], [6.4, -2]], s), 2.6, _white_(), Vector3(0, 78, 16.4), Basis.IDENTITY, 0.9)
			for k in 4: _plate(back, _both([[7.2, 0.7], [13.6, 0.9], [13.6, -0.5], [7.2, -0.6]], s), 0.9, f.slot(0) if k % 2 == 0 else _gun(), Vector3(0, 85 - k * 2.2, 18.8), Basis.IDENTITY, 0.1, false)
			var aim_ := Transform3D(Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, s * 0.10), Vector3(s * 10.6, 70, 15) * S)
			f.add(loft([[-4, 3.6, 3.6, 3.6], [0, 4.8, 4.8, 4.8], [4, 4.4, 4.4, 4.4], [10, 6.4, 6.4, 6.4]], 24), _gun(), aim_, back)
			for q: Array in [[4.0, 4.6], [10.0, 6.3]]: f.add(f.ring(q[1], 0.9, 40), chrome() if q[0] < 5 else _warn(), aim_ * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, q[0]) * S), back)
			f.add(f.tube(5.4, 5.4, 0.8, 30), f.slot(1), aim_ * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 10.0) * S), back, false)
			_armor(back, _both([[0.8, 6], [10, 6.4], [12, 0], [7, -11], [1.4, -9]], s), 4, _white_(), Vector3(0, 46, 4.6), Basis(Vector3.UP, s * 0.22), 1.2)
			_armor(back, _both([[2.8, 3], [8, 3.6], [8.6, -0.6], [5.4, -6.4]], s), 1.4, _blue(), Vector3(0, 46, 8.4), Basis(Vector3.UP, s * 0.22), 0.4)
			_armor(back, _both([[1, 0.8], [5.4, 2.0], [5.4, 0.8], [1, -0.6]], s), 1.0, _warn(), Vector3(0, 57, 8.4), Basis(Vector3.UP, s * 0.16), 0.2)
			_armor(back, _both([[1, 6], [7, 5], [6, -5], [1, -6]], s), 4, _white_(), Vector3(0, 59, 4.6), Basis(Vector3.UP, s * 0.18), 0.9)
		# Nucleo del pecho.
		f.add(f.frame(Forge.ngon(6.4, 6, 0.0), Forge.ngon(4.2, 6, 0.0), 0, 3.4, 0.8), _gun(), Transform3D(FACED, Vector3(0, 72, 11.4) * S), n)
		f.add(f.prism(Forge.ngon(4.2, 6, 0.0), 0, 1.6, 0.4, true), f.slot(1), Transform3D(FACED, Vector3(0, 72, 11.4) * S), n, false)
		_armor(n, [[-5, 3], [5, 3], [3.4, -7], [0, -10], [-3.4, -7]], 5, _warn(), Vector3(0, 45, 6.6), Basis.IDENTITY, 1.0)
		_hoop(n, Vector3(0, 85.6, 0), 6.4, 1.6, _gun())


	func _build_head(n: Node3D) -> void:
		_armor(n, [[-5.6, 7], [-3.6, 10.4], [3.6, 10.4], [5.6, 7], [5.4, -2], [3, -6], [-3, -6], [-5.4, -2]], 10.6, _white_(), Vector3(0, 0, -5.4), Basis.IDENTITY, 1.8)
		_armor(n, [[-5.0, 2.0], [5.0, 2.0], [4.4, -1.0], [1.2, -0.2], [0, -1.2], [-1.2, -0.2], [-4.4, -1.0]], 1.2, _gun(), Vector3(0, 2.0, 5.0), Basis.IDENTITY, 0.3)
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0.8, 0.0], [4.2, 1.5], [3.8, -0.1], [1.2, -0.9]], s), 0.8, f.slot(0), Vector3(0, 2.0, 6.0), Basis.IDENTITY, 0.05, false)
			_armor(n, _both([[0.4, 0.6], [2.6, 0], [2.0, -5], [0.4, -6]], s), 2.2, _white_(), Vector3(0, -0.6, 4.8), Basis(Vector3.UP, s * 0.3), 0.5)
			_armor(n, _both([[0, 4], [2.6, 5], [3.4, -3], [0, -4.6]], s), 7, _blue(), Vector3(s * 5.0, 2, -4), Basis.IDENTITY, 0.8)
			# Antena en uve.
			_armor(n, _both([[0.2, -0.8], [0.4, 1.2], [15, 13], [13.6, 9.6]], s), 1.2, _warn(), Vector3(0, 7.0, 5.0), Basis(Vector3.UP, s * 0.12), 0.2)
			_armor(n, _both([[0.2, -0.6], [0.4, 1.0], [11, 4.4], [9, 2.2]], s), 1.0, _white_(), Vector3(0, 6.4, 5.4), Basis(Vector3.UP, s * 0.12), 0.2)
		_armor(n, [[-1.4, -2], [1.4, -2], [1.0, 8], [-1.0, 8]], 7, _blue(), Vector3(0, 7.0, -3), Basis(Vector3.RIGHT, -0.30), 0.6)
		_plate(n, [[-1.0, 1.0], [1.0, 1.0], [0.7, -1.4], [-0.7, -1.4]], 0.8, f.slot(1), Vector3(0, 7.4, 6.0), Basis.IDENTITY, 0.1, false)
		_armor(n, [[-1.8, 0], [1.8, 0], [1.2, -3], [-1.2, -3]], 1.6, _warn(), Vector3(0, -4.4, 5.6), Basis.IDENTITY, 0.3)


	## Pierna desde la cadera (origen) hasta el pie en y -43.
	func _build_leg(n: Node3D, s: float) -> void:
		var tilt := Basis(Vector3.BACK, s * 0.10)
		var sub := Node3D.new()
		n.add_child(sub)
		sub.basis = tilt
		_blob(sub, Vector3(0, 0, 0), Vector3(5.4, 5.4, 5.4), _gun())
		_turn(sub, [[-20, 4.4, 4.4, 4.4], [-2, 5, 5, 5]], _gun())
		_armor(sub, [[-5.6, 1], [5.6, 1], [6.4, -10], [4, -17], [-4, -17], [-6.4, -10]], 10, _white_(), Vector3(0, 0, -4), Basis.IDENTITY, 1.8)
		_armor(sub, [[-3, 0], [3, 0], [3.4, -9], [0, -13], [-3.4, -9]], 1.6, _blue(), Vector3(0, -1, 5.8), Basis.IDENTITY, 0.6)
		_blob(sub, Vector3(0, -20.4, 0.4), Vector3(4.6, 4.2, 4.6), _gun())
		_armor(sub, [[0, 5.6], [4.6, 2], [3.6, -4], [0, -7], [-3.6, -4], [-4.6, 2]], 3.4, _warn(), Vector3(0, -20, 4.4), Basis.IDENTITY, 0.8)
		_armor(sub, [[-5.0, 0], [5.0, 0], [8.4, -10], [7.2, -18], [-7.2, -18], [-8.4, -10]], 12, _white_(), Vector3(0, -23.6, -5.4), Basis.IDENTITY, 2.0)
		_armor(sub, [[-2.4, 0], [2.4, 0], [4.4, -9], [3.4, -15], [-3.4, -15], [-4.4, -9]], 1.6, _blue(), Vector3(0, -24.6, 6.4), Basis.IDENTITY, 0.5)
		for j: float in [-1.0, 1.0]: _plate(sub, _both([[5.2, -5], [6.6, -8], [6.0, -15], [5.0, -14]], j), 1.0, f.slot(0), Vector3(0, -23.6, 6.2), Basis.IDENTITY, 0.05, false)
		# Gemelo con su tobera.
		var calf := _rear(sub)
		_armor(calf, [[-4.6, 0], [4.6, 0], [6.6, -8], [4.6, -16], [-4.6, -16], [-6.6, -8]], 3, _blue(), Vector3(0, -23.6, 5.6), Basis.IDENTITY, 1.0)
		for k in 3: _plate(calf, [[-3.0, 0.6], [3.0, 0.6], [2.8, -0.6], [-2.8, -0.6]], 0.9, f.slot(0), Vector3(0, -28 - k * 2.4, 8.4), Basis.IDENTITY, 0.05, false)
		_armor(calf, [[-4.0, 0], [4.0, 0], [4.6, -9], [2.4, -14], [-2.4, -14], [-4.6, -9]], 2, _white_(), Vector3(0, -1.6, 4.8), Basis.IDENTITY, 0.9)
		f.add(loft([[-8, 5, 4, 1, 0], [0, 6.6, 6, 1, 0], [9, 6.2, 4.4, 1, 0], [16, 4.4, 2.0, 1, 0]], 20, 0.7), _gun(), _shift(Vector3(0, -43, 1)), sub)
		_armor(sub, [[-4.4, 2.6], [4.4, 2.6], [5, -1], [-5, -1]], 1.6, _white_(), Vector3(0, -40.6, 12), Basis(Vector3.RIGHT, -0.8), 0.5)


	func _build_shoulder(n: Node3D, s: float) -> void:
		_blob(n, Vector3(-s * 4, -2, 0), Vector3(6.4, 6.4, 6.4), _gun())
		_armor(n, _both([[-7, 7], [-2, 13], [13, 9], [17, -2], [12, -11], [-4, -8]], s), 17, _white_(), Vector3(0, 0, -8.6), Basis.IDENTITY, 2.6)
		_armor(n, _both([[-3, 7], [9, 5], [12, -1], [8.4, -6], [-2, -4]], s), 2.6, _blue(), Vector3(0, 0, 8.0), Basis.IDENTITY, 0.9)
		_plate(n, _both([[0, 1.6], [8, 0.2], [8, -1.4], [0, 0.0]], s), 1.0, f.slot(0), Vector3(0, 1.4, 10.2), Basis.IDENTITY, 0.05, false)
		for k in 2: _armor(n, _both([[-2, 0], [10, -2], [15, -10 - k * 2], [2, -9]], s), 13 - k * 3, _gun() if k == 1 else _white_(), Vector3(s * k * 1.4, -9 - k * 5.6, -6.6 + k * 1.4), Basis.IDENTITY, 1.2)
		_armor(n, _both([[-1.6, -1], [1.8, 1.6], [7, 1], [4, -2.2]], s), 1.2, _warn(), Vector3(s * 5, -7.6, 8.4), Basis.IDENTITY, 0.3)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-10, 3.6, 3.6, 3.6], [10, 3.4, 3.4, 3.4]], _gun())
		_armor(n, [[-4.4, 6], [4.4, 6], [3.8, -7], [-3.8, -7]], 8.4, _white_(), Vector3(0, 0, -4.2), Basis.IDENTITY, 1.3)


	func _build_cuff(n: Node3D) -> void:
		_blob(n, Vector3(0, -10.6, 0), Vector3(4.4, 4.4, 4.4), _gun())
		_armor(n, [[-5.6, -8], [5.6, -8], [6.0, 4], [4.2, 9.6], [-4.2, 9.6], [-6.0, 4]], 10.4, _white_(), Vector3(0, 0, -5.2), Basis.IDENTITY, 1.8)
		_armor(n, [[-3.0, -6], [3.0, -6], [3.4, 3], [0, 7.6], [-3.4, 3]], 1.4, _blue(), Vector3(0, 0, 5.0), Basis.IDENTITY, 0.5)
		_plate(n, [[-0.6, -4], [0.6, -4], [0.6, 3], [-0.6, 3]], 0.8, f.slot(0), Vector3(0, 0, 6.4), Basis.IDENTITY, 0.05, false)


	func _build_palm(n: Node3D) -> void:
		_grab(n, _gun(), 1.05, 7.6, 0.18, 0.50)


	## Cañon a lo largo de +Z, con el eje en el origen.
	func _build_gun(n: Node3D) -> void:
		var along := Basis(Vector3.RIGHT, PI / 2)
		f.add(loft([[-19, 4, 4, 4], [-16, 6.6, 6.6, 6.6], [6, 7.2, 7.2, 7.2], [10, 5.6, 5.6, 5.6]], 8, 0.85), _white_(), Transform3D.IDENTITY, n)
		f.add(loft([[-14, 7.4, 3.4, 3.4], [2, 8.0, 3.4, 3.4]], 8, 0.85), _blue(), Transform3D.IDENTITY, n)
		f.add(f.tube(4.4, 4.4, 34, 24), _gun(), Transform3D(along, Vector3(0, 0, 25) * S), n)
		for k in 4: _hoop(n, Vector3(0, 0, 14 + k * 6.4), 4.7, 0.9, f.slot(1) if k % 2 == 1 else chrome(), along, k % 2 == 0)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(PackedVector2Array([Vector2(s * 3.6, 8), Vector2(s * 7.4, 10), Vector2(s * 7.0, 46), Vector2(s * 4.2, 52)]), -2.4, 2.4, 0.8, true), _white_(), Transform3D.IDENTITY, n)
			f.add(f.prism(PackedVector2Array([Vector2(s * 5.0, 14), Vector2(s * 6.4, 14), Vector2(s * 6.2, 42), Vector2(s * 5.0, 42)]), 2.0, 3.0, 0.1, true), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.tube(4.2, 5.6, 6, 24), _gun(), Transform3D(along, Vector3(0, 0, 44) * S), n)
		_hoop(n, Vector3(0, 0, 47), 5.2, 1.0, _warn(), along)
		f.add(f.tube(3.8, 3.8, 1.0, 24), f.slot(1), Transform3D(along, Vector3(0, 0, 46.4) * S), n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var fire := swell(t, HIT - 0.05, HIT - 0.02, 1.06, 1.16)
		var brace := smoothstep(0.50, 0.68, t) * (1.0 - smoothstep(1.24, 1.46, t))
		var kick := fire * (0.6 + 0.4 * sin(now * 70.0))
		var out := _stand(t, Vector3(0, 38, 4), 4.0, Basis(Vector3.RIGHT, -0.05 * kick + 0.05 * brace) * Basis(Vector3.UP, _m * 0.14 * brace), 0.68, 1.80, 0.0)
		out = clampf(out, 0.0, 1.0)
		# Cada pieza llega por su cuenta y encaja; al irse, se separan.
		var away := smoothstep(1.46, 1.74, t)
		for q: Array in _bits:
			var in_ := land(t, q[3], float(q[3]) + 0.20, 1.1)
			(q[0] as Node3D).position = ((q[1] as Vector3) + (q[2] as Vector3) * (1.0 - in_ + 0.8 * away)) * S
			(q[0] as Node3D).scale = Vector3.ONE * maxf(clampf((t - float(q[3])) / 0.08, 0.0, 1.0) * (1.0 - away) * left, 0.01)
		# Cañones: de la espalda al hombro, y al rival.
		for i in 2:
			var s: float = _guns[i][1]
			var in_ := land(t, 0.28, 0.44, 0.9)
			var seat := Vector3(s * 17, 92 - 3.0 * kick, -8 - 5.0 * kick)
			var goal_ := _inside(_end + Vector3(0, 6, 0) * S - _world(seat))
			var over := land(t, 0.44, 0.62, 0.35) * (1.0 - smoothstep(1.26, 1.44, t))
			var rest := Vector3(s * 0.30, 0.95, -0.35).normalized()
			var way := rest.slerp(goal_, clampf(over, 0.0, 1.04)).normalized()
			var node: Node3D = _guns[i][0]
			node.transform = Transform3D(look(way, Vector3(0, 0, 1)).scaled_local(Vector3.ONE * maxf(clampf((t - 0.26) / 0.10, 0.0, 1.0) * (1.0 - away) * left, 0.01)), (seat + Vector3(s * 40, 30, -20) * (1.0 - in_)) * S)
			var mouth := _body.transform * (node.transform * (Vector3(0, 0, 49) * S))
			for j in 2:
				stretch(_beams[i][j], mouth, _end + Vector3(s * 3, 6, 0) * S)
				Forge.dial(_beams[i][j], [0.42, 0.70][j] * fire * (0.9 + 0.1 * sin(now * 60.0 + i)) * left)
			(_muzzle[i] as Node3D).position = mouth
			Forge.dial(_muzzle[i], 0.13 * maxf(swell(t, 0.60, HIT - 0.06, HIT - 0.04, HIT), fire) * left)
			(_drink[i] as Node3D).position = mouth
			tune(_drink[i], {"t": now, "on": 1.1 * swell(t, 0.58, 0.64, HIT - 0.08, HIT - 0.03) * left})
			_jets[i].transform = Transform3D((_body.transform.basis.orthonormalized() * look(way, Vector3(0, 0, 1)) * Basis(Vector3.RIGHT, PI / 2)).scaled_local(Vector3(0.3 + 0.9 * fire, 1, 0.3 + 0.9 * fire)), mouth)
			Forge.dial(_jets[i], 0.45 * swell(t, HIT - 0.05, HIT - 0.02, HIT + 0.02, HIT + 0.14) * left)
		for key: String in ["R", "L"]:
			var s := _m if key == "R" else -_m
			_reach(key, Vector3(s * 23, 74, 1), Vector3(s * 33, 42, 11).lerp(Vector3(s * 27, 84, 22), brace), Vector3(s, -0.5, -0.4), 21, 21, Vector3(s * 0.15, -1, 0.3).lerp(Vector3(-s * 0.4, 1, 0.1), brace), Vector3(0, 0, 1))
			for part: String in ["arm", "cuff", "hand"]:
				(_limbs[part + key] as Node3D).scale = Vector3.ONE * maxf(land(t, 0.22, 0.36, 0.6) * (1.0 - away) * left, 0.01)
		_core.set_shader_parameter("power", 0.6 + 1.9 * smoothstep(0.5, 0.8, t) * (1.0 - smoothstep(1.06, 1.3, t)))
		_eyes.set_shader_parameter("power", 0.4 + 1.3 * smoothstep(0.34, 0.42, t))
		# La carta aguanta un instante al rojo dentro del rayo y se deshace.
		var b := t - HIT
		if _prey != null:
			_prey.visible = struck and b < MELTS and not held
			var hot := smoothstep(0.0, MELTS, b)
			_prey.transform = Transform3D(Basis(Vector3.RIGHT, 0.25 * hot) * Basis(Vector3.UP, -_roll + 0.03 * sin(now * 90.0)), Forge.place(_ground.x, _ground.y, 3 + 10 * hot))
			tune(_prey, {"dim": 0.95 + 1.1 * hot})
		var mass := 15.0 * swell(b, 0.0, 0.08, MELTS, MELTS + 0.05) + 40.0 * smoothstep(MELTS, MELTS + 0.14, b)
		_molten.visible = b > 0.0 and b < MELTS + 0.34 and (struck or held) and _alive() > 0.02
		_molten.transform = Transform3D(Basis.from_scale(Vector3(1, 0.7, 1) * maxf(mass, 0.01)), _end + Vector3(0, 6, 0) * S)
		tune(_molten, {"t": now * 1.6, "heat": 1.5, "gone": 0.95 * smoothstep(MELTS + 0.02, MELTS + 0.32, b)})
		Forge.dial(_merge, 0.16 * swell(b, 0.0, 0.04, MELTS + 0.04, MELTS + 0.24) * _alive())
		tune(_burn, {"age": maxf(b, 0.0), "open": clampf(b / 0.12, 0.0, 1.0) * (1.0 - smoothstep(0.55, 0.9, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_slag, {"t": b - MELTS})
		_boom(b - MELTS, 0.26, 0.02)


## El señor del volcan: de roca y magma, golpea la mesa y bajo la carta crece un volcan que la lanza ardiendo.
class Ifrit extends Body.Champion:
	const HIT := 0.86
	const ENDS := 2.15
	const BREAKS := 0.0
	const CRUSH := 0.30
	const MAGMA := "shader_type spatial;\nrender_mode unshaded, shadows_disabled;" + Forge.NOISE + """
uniform float t = 0.0;
uniform float heat = 1.0;
uniform float gone = 0.0;
uniform float size = 0.17;
uniform float peak = 0.0;
varying vec3 p;
varying vec3 w;
varying vec3 up;
void vertex() { p = VERTEX * 100.0; w = abs(NORMAL); up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz; }
float rock(vec2 q) { return noise(q * size) * 0.55 + noise(q * size * 2.6 + 9.0) * 0.30 + noise(q * size * 7.0) * 0.15; }
void fragment() {
	vec3 k = pow(w, vec3(3.0)); k /= (k.x + k.y + k.z);
	vec2 flow = vec2(0.0, t * 1.4);
	float n = rock(p.zy + flow + 31.0) * k.x + rock(p.xz + 47.0) * k.y + rock(p.xy + flow) * k.z;
	float crack = smoothstep(0.030, 0.006, abs(n - 0.48));
	float glow = smoothstep(0.085, 0.0, abs(n - 0.48));
	vec3 l = normalize(up);
	float lit = 0.35 + 0.65 * clamp(dot(l, normalize(vec3(-0.35, 0.80, 0.50))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 3.0);
	vec3 c = mix(vec3(0.030, 0.020, 0.020), vec3(0.23, 0.165, 0.15), n) * lit * 1.9;
	c += vec3(1.0, 0.16, 0.01) * glow * 0.42 * heat;
	c = mix(c, vec3(1.9, 0.75, 0.12), crack * clamp(heat, 0.0, 1.0));
	c += vec3(1.0, 0.24, 0.03) * rim * 0.40 * heat;
	float top = smoothstep(22.0, 47.0, p.y) * peak;
	c = mix(c, vec3(1.9, 0.62, 0.08), top * smoothstep(0.62, 0.40, n + 0.10 * sin(p.x * 0.9)) );
	if (n + 0.1 < gone) discard;
	ALBEDO = c;
}
"""
	var _magma: ShaderMaterial
	var _flames := []
	var _palms := []
	var _seam := []
	var _cone: MeshInstance3D
	var _peak: ShaderMaterial
	var _lake: MeshInstance3D
	var _fount := []
	var _bombs: MultiMeshInstance3D
	var _embers: MultiMeshInstance3D
	var _husk: MeshInstance3D
	var _crack: MeshInstance3D
	var _roll := 0.0
	var _geyser := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.26, 0.03)))
		_magma = forge.paint(MAGMA, {})
		_peak = forge.paint(MAGMA, {"size": 0.12, "peak": 1.0})
		_summon(dress, 1.0, Color(1.0, 0.92, 0.45), {"reach": 170.0, "fall": 90.0, "until": 0.4, "spread": 0.8}, Color(0.20, 0.10, 0.08))
		_lit = 1.0
		_portal(100.0, 0.34)
		_body = _part(["ifrit"], _build_body)
		_dress(_body)
		_give_arms("ifrit", _build_arm, _build_cuff, _build_palm)
		for k: String in _limbs: _dress(_limbs[k])
		_flames = _blaze(17)
		_palms = _blaze(10)
		for i in 8: _seam.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 2.6, Color(1.0, 0.45, 0.10)))
		_cone = f.add(loft([[0, 54, 54, 54], [5, 44, 45, 43], [15, 32, 33, 31], [28, 22, 23, 21], [44, 15.6, 16, 15], [54, 13.4, 14, 13], [53, 10.6, 11, 10], [44, 8, 8, 8]], 44), _peak, Transform3D.IDENTITY, null, false)
		_lake = f.halo(Vector3.ZERO, 74, Color(1.0, 0.62, 0.16), 0.0)
		_fount = _blaze(22)
		_geyser = [laser(12.0, tone), laser(5.0, Color(1.0, 0.85, 0.45))]
		_bombs = _chunks(f.box(6.0, 5.4, 5.4, 1.4), 80, {"size": 1.3, "spin": 9.0, "deep": Color(0.10, 0.03, 0.02), "bright": Color(1.0, 0.42, 0.08)})
		_embers = cubes(RISE, 110, [Color(1.0, 0.5, 0.1), Color(1.0, 0.8, 0.3), Color(1.0, 0.25, 0.05)], {"shape": Vector3(44, 34, 110), "on": 0.0}, spot(0, -20, 20))
		_crack = _floor(Vector2(200, 200), Base.CRACKS, {"tone": tone})


	## El taller junta las piezas por material: las de roca se pintan aqui de magma vivo.
	func _dress(node: Node) -> void:
		for item in node.get_children():
			if item is MeshInstance3D and item.material_override == _rockbed(): item.material_override = _magma
			_dress(item)


	func _rockbed() -> ShaderMaterial: return f.metal(Color(0.201, 0.099, 0.051), 0.9, 0.0, 0.0)
	func _glass_() -> ShaderMaterial: return f.metal(Color(0.045, 0.035, 0.05), 0.12, 0.3, 0.95)
	func _brass() -> ShaderMaterial: return f.metal(Color(0.85, 0.42, 0.10), 0.26, 0.4, 0.92)


	func take(art: Texture2D, roll: float) -> void:
		_roll = roll
		var flat := PlaneMesh.new()
		flat.size = Vector2(50, 72) * S
		_husk = f.add(flat, f.paint(Base.DECAY.replace("vec3(grey) * vec3(0.55, 0.42, 0.20)", "vec3(grey) * vec3(0.16, 0.10, 0.08)"), {"art": art, "tone": Color(1.0, 0.36, 0.05)}), Transform3D.IDENTITY, null, false)


	func _build_body(n: Node3D) -> void:
		var rock := _rockbed()
		_turn(n, [[-24, 18, 13, 13], [-10, 14, 10, 10], [4, 12.4, 8.4, 9.4], [18, 15.4, 8.8, 10.4], [32, 21, 10, 12.4], [42, 23, 10.6, 13], [50, 18, 9.4, 9.6], [56, 10.4, 7.6, 7.4], [62, 7.6, 7, 6.6]], rock)
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0.8, 6], [9, 9], [19, 5.6], [17, -3.4], [9, -8.4], [0.8, -5.6]], s), 3.2, rock, Vector3(0, 40, 10.6), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.12), 1.8)
			for k in 3: _plate(n, _both([[0.5, 3], [7.4, 4], [6.4, -2], [0.5, -3.4]], s), 1.8, rock, Vector3(0, 26 - k * 6.8, 8.6 - k * 0.2), Basis(Vector3.UP, s * 0.18), 0.8)
			# Hombreras de obsidiana en esquirlas.
			_blob(n, Vector3(s * 21, 47, 0), Vector3(11, 9.6, 10), rock)
			for k in 6:
				var a := -0.55 + k * 0.36
				_taper(n, [Vector3(s * (15 + k * 2.6), 53 - k * 2.0, 3 - k * 0.6), Vector3(s * (17 + k * 4.0), 61 - k * 2.6, 3), Vector3(s * (20 + k * 5.0), 68 - k * 4.0, 1), Vector3(s * (24 + k * 5.4 + 3 * sin(a)), 80 - k * 7.4, -3)], 3.6 - k * 0.2, 0.1, _glass_(), 12, 0.8)
			# Cuernos enormes hacia delante y arriba.
			_taper(n, [Vector3(s * 5, 78, 2), Vector3(s * 24, 82, 6), Vector3(s * 33, 100, 4), Vector3(s * 16, 119, 0)], 4.8, 0.1, _glass_(), 28, 0.8)
			for k in 4:
				var c := curve(Vector3(s * 5, 78, 2), Vector3(s * 24, 82, 6), Vector3(s * 33, 100, 4), Vector3(s * 16, 119, 0), 0.10 + k * 0.10)
				var d := curve(Vector3(s * 5, 78, 2), Vector3(s * 24, 82, 6), Vector3(s * 33, 100, 4), Vector3(s * 16, 119, 0), 0.14 + k * 0.10)
				_hoop(n, c, 4.6 - k * 0.42, 0.9, _brass(), Forge.span(c, d).basis.orthonormalized())
			_plate(n, _both([[0.8, -0.9], [5.4, 2.4], [5.0, -0.1], [2.2, -1.9]], s), 1.0, f.slot(0), Vector3(0, 71.4, 7.8), Basis(Vector3.UP, s * 0.28), 0.1, false)
			_plate(n, _both([[0.2, -0.4], [6.6, 4.4], [6.8, 2.4], [0.4, -2.2]], s), 2.0, _glass_(), Vector3(0, 73.0, 7.6), Basis(Vector3.UP, s * 0.26), 0.4)
			for k in 3: _taper(n, [Vector3(s * (3 + k * 1.8), 62.6 + k * 0.7, 7.4 - k), Vector3(s * (4 + k * 2.4), 56, 9.6 - k), Vector3(s * (3 + k * 2.6), 50, 11 - k), Vector3(s * (1 + k * 3.6), 43 + k * 3, 14 - k)], 2.0, 0.1, _glass_(), 12)
			# Ceñidor.
			for k in 3: _trimmed(n, _both([[-4.4, 4], [4.4, 4], [4.8, -8], [0, -12], [-4.8, -8]], s), 1.6, _glass_(), _brass(), Vector3(s * (4 + 6.8 * k), -2 + k * 1.4, 11.4 - 2.4 * k), Basis(Vector3.UP, s * 0.36 * k), 0.7)
		_turn(n, [[59.6, 3, 4, 5, -3], [62.4, 5.4, 6, 7.0, -1.4], [67, 7.0, 7.6, 8.0, 0], [73, 7.4, 8, 7.8, 0], [78, 7.0, 7.6, 6.6, 0], [83, 4, 4.4, 3.6, 0]], rock)
		_plate(n, [[-4.8, 1.4], [-2.4, 0.4], [0, 1.0], [2.4, 0.4], [4.8, 1.4], [3.4, -2.6], [0, -3.6], [-3.4, -2.6]], 0.9, f.slot(1), Vector3(0, 64.6, 7.8), Basis.IDENTITY, 0.1, false)
		for k in 6: _taper(n, [Vector3((k - 2.5) * 1.5, 66, 8.2), Vector3((k - 2.5) * 1.5, 65, 8.9), Vector3((k - 2.5) * 1.5, 64.2, 9.0), Vector3((k - 2.5) * 1.4, 62.8, 8.8)], 0.75, 0.05, _glass_(), 6)
		_blob(n, Vector3(0, 39, 13.4), Vector3(4.4, 5.4, 2.2), f.slot(1), Basis.IDENTITY, false)
		_hoop(n, Vector3(0, 39, 13.6), 5.6, 1.2, _brass(), Basis(Vector3.RIGHT, PI / 2))
		_blob(n, Vector3(0, -1, 12.4), Vector3(4.4, 4.4, 2), _brass())


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-12, 6.8, 6.8, 6.8], [-3, 7.8, 7.6, 7.8], [5, 6.8, 6.6, 7], [12, 5.2, 5.2, 5.2]], _rockbed())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-13, 5.4, 5.4, 5.4], [-4, 7.4, 7.2, 7.2], [6, 6.0, 6.0, 6.0], [13, 5.0, 5.0, 5.0]], _rockbed())
		_turn(n, [[-1, 8.0, 8.0, 8.0], [10, 6.2, 6.2, 6.2]], _glass_(), Transform3D.IDENTITY, 10)
		for q: Array in [[-1.0, 7.8], [10.0, 6.2]]: _hoop(n, Vector3(0, q[0], 0), q[1], 1.1, _brass())


	func _build_palm(n: Node3D) -> void:
		_grab(n, _rockbed(), 1.65, 11.0, 0.28, 0.60, _glass_())


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var raise := smoothstep(0.34, 0.56, t)
		var slam := pow(clampf((t - 0.62) / 0.09, 0.0, 1.0), 2.0) * (1.0 - smoothstep(1.26, 1.48, t))
		var out := _stand(t, Vector3(0, 18, 4), 128.0, Basis(Vector3.RIGHT, 0.20 * slam - 0.08 * raise * (1.0 - slam)) * Basis(Vector3.BACK, -_m * 0.05 * slam), 0.70, 1.82)
		_magma.set_shader_parameter("t", now)
		_magma.set_shader_parameter("heat", 0.75 + 0.35 * raise + 0.10 * sin(now * 6.0))
		for key: String in ["R", "L"]:
			var s := _m if key == "R" else -_m
			var low := Vector3(s * 38, 20, 14)
			var high := Vector3(s * 34, 86, 10)
			var down := Vector3(s * 27, 16, 32)
			_reach(key, Vector3(s * 22, 46, 0), low.lerp(high, raise).lerp(down, slam), Vector3(s, 0.0, -0.2), 26, 27, Vector3(s * 0.2, 1, 0.1).lerp(Vector3(-s * 0.1, -1, 0.35), slam), Vector3(0, 0, 1))
		_core.set_shader_parameter("power", 0.8 + 1.4 * raise * (1.0 - smoothstep(1.2, 1.5, t)))
		_eyes.set_shader_parameter("power", 1.8)
		tune(_embers, {"t": now, "on": 0.9 * swell(t, 0.10, 0.2, 1.40, 1.66) * left})
		# Melena y hombros de fuego.
		for i in _flames.size():
			var head := i < 9
			var root := Vector3((i - 4) * 1.9, 81 - absf(i - 4) * 0.7, -1) if head else Vector3((-1.0 if i % 2 == 0 else 1.0) * (17 + ((i - 9) / 2) * 3.6), 55 - ((i - 9) / 2) * 1.6, -2)
			var u := fposmod(now * 1.5 + i * 0.37, 1.0)
			var p := root + Vector3(sin(i * 2.1 + now * 3.0) * 3.0 * u + (root.x * 0.45 * u if head else 0.0), (34.0 if head else 20.0) * u, -4.0 * u)
			_flames[i].visible = out > 0.4 and left > 0.02
			_flames[i].position = _world(p)
			_flames[i].scale = Vector3.ONE * (6.6 if head else 4.6) * (1.0 - 0.75 * u) * clampf(out, 0.01, 1.0)
			(_flames[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.22 + 0.46 * u)
		for i in _palms.size():
			var hand: Node3D = _limbs["handR" if i % 2 == 0 else "handL"]
			var u := fposmod(now * 2.0 + i * 0.31, 1.0)
			var on := swell(t, 0.36, 0.48, 1.10, 1.30) * left
			_palms[i].visible = on > 0.05
			_palms[i].position = _body.transform * (hand.transform * (Vector3(sin(i * 2.4) * 3, 8, 2) * S)) + Vector3(0, 16 * u, -12 * u) * S
			_palms[i].scale = Vector3.ONE * 5.4 * (1.0 - 0.7 * u) * maxf(on, 0.01)
			(_palms[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.22 + 0.46 * u)
		# La lava corre bajo la mesa hasta la carta.
		var run := smoothstep(0.69, HIT, t)
		for i in _seam.size():
			var u0 := i / float(_seam.size())
			var u1 := (i + 1) / float(_seam.size())
			tune(_seam[i], {"a": _path(u0, 3.0, 5.0 * sin(i * 2.2)) / S, "b": _path(u1, 3.0, 5.0 * sin((i + 1) * 2.2)) / S, "t": floorf(now * 7.0) * 0.3 + i, "power": 1.0 * smoothstep(u0, u1, run) * (1.0 - smoothstep(1.10, 1.44, t)) * left if _end.y <= 0.0 else 0.0})
		# El volcan.
		var b := t - HIT
		var grow := land(b, -0.02, 0.16, 0.5) * (1.0 - smoothstep(0.66, 0.96, b))
		_cone.visible = grow > 0.02 and _alive() > 0.02 and _end.y <= 0.0
		_cone.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2).scaled(Vector3(lerpf(0.72, 0.92, grow), maxf(grow, 0.01), lerpf(0.72, 0.92, grow))), _end + Vector3(0, 0.4, 0) * S)
		_peak.set_shader_parameter("t", -now * 5.0)
		_peak.set_shader_parameter("heat", 1.0 - 0.5 * smoothstep(0.4, 0.8, b))
		var mouth := _end + Vector3(0, 51 * grow, 0) * S
		_lake.position = mouth
		Forge.dial(_lake, 0.55 * swell(b, 0.04, 0.14, 0.50, 0.80) * _alive())
		var blow := swell(b, 0.13, 0.18, 0.44, 0.66)
		for i in 2:
			stretch(_geyser[i], mouth, mouth + Vector3(0, 64, -8) * S)
			Forge.dial(_geyser[i], [0.22, 0.40][i] * blow * _alive())
		for i in _fount.size():
			var u := fposmod((t - HIT - 0.13) * 2.2 - i / float(_fount.size()), 1.0)
			var g := i * 2.4
			_fount[i].visible = blow > 0.04 and b > 0.13 and _alive() > 0.02
			_fount[i].position = mouth + Vector3(cos(g) * 26 * u * u, 110 * u - 34 * u * u, sin(g) * 22 * u * u - 10 * u) * S
			_fount[i].scale = Vector3.ONE * (8.0 + 13.0 * u) * (1.0 - smoothstep(0.72, 1.0, u) * 0.9) * clampf(blow * 1.4, 0.01, 1.0)
			(_fount[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.20 + 0.52 * u)
		if _husk != null:
			var ride := land(b, 0.0, 0.16, 0.3)
			var toss := smoothstep(0.14, 0.40, b)
			_husk.visible = struck and b < 0.50 and not held
			_husk.transform = Transform3D(Basis(Vector3.RIGHT, 0.30 * ride + 2.2 * toss) * Basis(Vector3.UP, -_roll + 1.2 * toss), Forge.place(_ground.x, _ground.y - 12 * toss, 2 + 48 * ride + 66 * toss))
			tune(_husk, {"gone": smoothstep(0.06, 0.48, b), "t": now, "dim": 0.95})
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.65, 1.0, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_bombs, {"t": b - 0.13})
		_boom(b, 0.18, 99.0)
		tune(_spark, {"t": b - 0.12})

extends "res://scenes/duel/duel_magic_kit_kaiba.gd"
## Dispensador que sale de debajo del mazo (Pen de Kaiba, K40): el suelo se abre a su alrededor, suben cuatro planchas,
## el techo se cierra encima y la caja saca boca y rodillos. Lo usan Upstart Goblin (duel_magic_decks_kaiba.gd) y
## Elegant Egotist (duel_magic_copies_kaiba.gd), cada una con su `pose`.

const READY := 0.46                # desde aqui puede escupir cartas
const FAR := Vector2(748, 458)     # centro de la caja en mi mazo; en el del rival, su reflejo
var _deck: Vector2
var _spin := 0.0
var _leds: ShaderMaterial
var _walls := []                   # [pieza, asiento]
var _roofs := []                   # [pieza, asiento, lado]
var _mouth: Node3D
var _rolls := []
var _slits := []
var _dust: MultiMeshInstance3D
var _glow: OmniLight3D


func _by(x: float, z: float, y: float) -> Vector3: return Forge.place(_deck.x, _deck.y) + Basis(Vector3.UP, _spin) * (Vector3(x, y, z) * S)
func _sit(n: Node3D, x: float, y: float, z: float, turn := Basis.IDENTITY) -> void: n.transform = Transform3D(Basis(Vector3.UP, _spin) * turn, _by(x, z, y))


## `foe`: el mazo es el del rival y la escena no esta girada.
func _box(foe: bool, ground: Texture2D) -> void:
	_deck = Vector2(1050, 600) - FAR if foe else FAR
	_spin = PI if foe else 0.0
	_leds = f.lamp_paint(tone, 1.1)
	for q: Array in [[4, -48, 43, 9], [4, 48, 43, 9], [43, 0, 8, 37]]:
		var c := _by(q[0], q[1], 0) / S
		_slits.append(pit(Vector2(c.x + Forge.CENTER_X, c.z), 64.0, ground, Vector2(q[2], q[3]), 0.8))
	for z: float in [-48.0, 48.0]: _walls.append([f.model(["dealer side", z], _build_side.bind(signf(z)), Transform3D.IDENTITY, null, [_leds]), Vector3(4, 0, z)])
	_walls.append([f.model(["dealer back"], _build_back, Transform3D.IDENTITY, null, [_leds]), Vector3(43, 0, 0)])
	for q: Array in [[-1.0, 62.0], [1.0, 34.0]]: _roofs.append([f.model(["dealer roof", q[0]], _build_roof.bind(q[0], q[1]), Transform3D.IDENTITY, null, [_leds]), Vector3(4, 50, q[0] * 48.0), q[0]])
	_mouth = f.model(["dealer mouth"], _build_mouth, Transform3D.IDENTITY, null, [_leds])
	for i in 2: _rolls.append(f.model(["dealer roll"], _build_roll, Transform3D.IDENTITY, null, [_leds]))
	_dust = smoke(40, _by(4, 0, 4), {"tone": Color(0.50, 0.53, 0.58), "ring": 46.0, "until": 0.22, "life": 0.6, "climb": 14.0, "drift": 34.0, "size": 30.0, "power": 0.24})
	_glow = f.lamp(_by(0, 30, 96), tone, 0.0, 2.0)


func _build_side(n: Node3D, s: float) -> void:
	put(n, f.box(82, 52, 11, 4), shell(), 0, 25, 0)
	put(n, f.box(68, 9, 12.6, 2), dark(), -1, 13, 0)
	put(n, f.box(56, 2.4, 1.6, 0.4), f.slot(0), -2, 35, s * 5.8, Basis.IDENTITY, false)
	for x: float in [-32.0, 32.0]: put(n, f.box(9, 40, 13.4, 3), steel(), x, 25, 0)
	for x: float in [-20.0, 0.0, 20.0]: put(n, f.box(12, 5, 13, 1.4), plate(Color(0.52, 0.60, 0.70)), x, 23, 0)


func _build_back(n: Node3D) -> void:
	put(n, f.box(11, 52, 86, 4), dark(), 0, 25, 0)
	for z: float in [-24.0, 0.0, 24.0]: put(n, f.box(13, 34, 12, 3), steel(), 0, 25, z)


## Media tapa: su bisagra, en el origen; cerrada va hacia el centro del mazo.
func _build_roof(n: Node3D, s: float, deep: float) -> void:
	put(n, f.box(80, 8, deep, 3), steel(), 0, 4, -s * deep / 2)
	put(n, f.box(60, 5, deep - 12, 2), shell(), 0, 8.4, -s * deep / 2)
	put(n, f.box(66, 1.8, 2, 0.4), f.slot(0), 0, 8.6, -s * (deep - 3), Basis.IDENTITY, false)
	f.add(f.tube(4.4, 4.4, 80, 18), chrome(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 2, 0) * S), n)
	for x: float in [-26.0, 26.0]: stud(Vector3(x, 10.8, -s * (deep / 2)) * S, 2.6, n)


func _build_mouth(n: Node3D) -> void:
	put(n, f.box(9, 22, 84, 3), steel(), 0, 11, 0)
	put(n, f.box(12, 5, 78, 2), shell(), -5, 26, 0, Basis(Vector3.BACK, -0.3))
	stripes(n, -5.2, 11, 0, 76, 12, Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)))


func _build_roll(n: Node3D) -> void:
	f.add(f.tube(6.4, 6.4, 74, 20), rubber(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)
	for z: float in [-28.0, -9.0, 9.0, 28.0]: f.add(f.tube(7, 7, 6, 20), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, z) * S), n)
	for i in 5: put(n, f.box(1.2, 1.6, 72, 0.3), f.slot(0), cos(i * TAU / 5) * 6.6, sin(i * TAU / 5) * 6.6, 0, Basis(Vector3.BACK, i * TAU / 5), false)


## `shut`, cuando empieza a guardarse (tarda 0,36). `kick`, el retroceso de cada disparo.
func _pose_box(t: float, shut: float, kick := 0.0) -> float:
	for i in 3: _slits[i].pose(smoothstep(0.0, 0.10, t) * (1.0 - smoothstep(shut + 0.28, shut + 0.36, t)))
	var here := t > 0.05 and t < shut + 0.32
	for i in 3:
		var up := land(t, 0.05 + 0.03 * i, 0.22 + 0.03 * i, 0.2) * (1.0 - smoothstep(shut + 0.12, shut + 0.29, t))
		_sit(_walls[i][0], _walls[i][1].x + kick, lerpf(-54, 0, up), _walls[i][1].z)
		_walls[i][0].visible = here
	var rise := land(t, 0.05, 0.22, 0.1) * (1.0 - smoothstep(shut + 0.12, shut + 0.29, t))
	for i in 2:
		var fold := land(t, 0.23 + 0.03 * i, 0.36 + 0.03 * i, 0.3) * (1.0 - smoothstep(shut + 0.02 - 0.02 * i, shut + 0.13, t))
		_sit(_roofs[i][0], _roofs[i][1].x + kick, _roofs[i][1].y + lerpf(-118, 0, rise), _roofs[i][1].z, Basis(Vector3.RIGHT, _roofs[i][2] * PI / 2 * (1.0 - fold)))
		_roofs[i][0].visible = here
	var out := land(t, 0.35, 0.45, 0.5) * (1.0 - smoothstep(shut, shut + 0.10, t))
	_sit(_mouth, -38 + kick + 14 * (1.0 - out), 0, 0)
	_mouth.visible = out > 0.02
	for i in 2:
		_sit(_rolls[i], lerpf(-14, -33, out) + kick, 33 + i * 15, 0, Basis(Vector3.BACK, (1 if i == 0 else -1) * now * 22.0))
		_rolls[i].visible = out > 0.02
	_leds.set_shader_parameter("power", lerpf(0.15, 1.1, smoothstep(0.36, 0.46, t)))
	tune(_dust, {"t": t - 0.05})
	_glow.light_energy = 0.10 * out
	return out


## Por donde sale cada carta.
func _lip() -> Vector3: return _by(-44, 0, 41)

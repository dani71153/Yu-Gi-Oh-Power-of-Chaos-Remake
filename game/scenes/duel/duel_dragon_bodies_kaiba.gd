extends RefCounted
## Cuerpo de los dragones que atacan en 3D en Kaiba (Pen de Kaiba, K29; LauncherSettings.dragon_look):
## asi Blue-Eyes Ultimate Dragon y Red-Eyes no parecen cortados sobre su carta.
##   Light: la carta suelta cubos que se vuelven acero y forman el dragon entero, con patas, cola y alas
##   de luz; al acabar se deshace.
##   Gate: la propia carta se parte en dos hojas y el dragon sube desde un hangar; al acabar baja y se cierra.
## Los cuellos, las cabezas y el golpe son de duel_monsters_attack_kaiba.gd, que en cada fotograma llama a
## move() y cuelga los cuellos de `base` (socket y lean).

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Lo comun: el pecho. `skin`: key, necks (lados de los cuellos: -1, 0, 1), plate y bone (color, aspereza,
## desgaste y brillo de las chapas), leds y glow (luces y su fuerza), beam (luz del dragon) y art (la carta).
class Body extends Kit:
	var base := Transform3D.IDENTITY   # donde esta el pecho
	var up := 0.0                      # 0-1: lo que han salido los cuellos
	var _skin: Dictionary
	var _ends: float
	var _torso: Node3D
	var _leds: ShaderMaterial


	func _init(forge: Forge, card: Vector2, skin: Dictionary, ends: float) -> void:
		super(forge, card, skin["beam"])
		_skin = skin
		_ends = ends


	## `left`: 1 entero, 0 se ha ido; `fallen`: se va porque su carta cayo.
	func move(_t: float, _left: float, _fallen: bool) -> void:
		pass


	## La cola, si la lleva, es del mismo material que el cuello: `link` monta uno de sus anillos.
	func grow_tail(_link: Callable) -> void:
		pass


	## De donde sale cada cuello, en unidades y desde el pecho, y hacia donde.
	func socket(side: float) -> Vector3:
		return Vector3(side * 15, 17, -13 - 6 * (1.0 - absf(side)))


	func lean(side: float) -> Vector3:
		return Vector3(side * 0.62, 0.80, -0.55).normalized()


	func _model(what: String, make: Callable, own: Array) -> Node3D:
		return f.model(["k29", what, _skin["key"]], make, Transform3D.IDENTITY, null, own)


	static func _poly(points: Array, side := 1.0) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Array in points: out.append(Vector2(p[0] * side, p[1]))
		return out


	## Contorno simetrico a partir de su mitad derecha, de delante atras.
	static func _both(right: Array) -> PackedVector2Array:
		var out := _poly(right)
		for i in range(right.size() - 1, -1, -1): out.append(Vector2(-right[i][0], right[i][1]))
		return out


	## Pecho, espalda y hombros. Mira a -Z, con el suelo en el origen. Huecos (slot): 0, luces; 2 y 3, chapa
	## y hueso; 4, juntas; 5, cromo.
	func _build_torso(n: Node3D) -> void:
		var plate := f.slot(2)
		var bone := f.slot(3)
		f.add(f.prism(_both([[13, -27], [21, -15], [22, 4], [15, 24], [8, 34]]), 0, 17, 6.0, true), plate, Transform3D.IDENTITY, n)
		f.add(f.prism(_both([[9, -24], [14, -10], [13, 8], [8, 24], [4, 31]]), 15, 23, 3.0, true), bone, Transform3D.IDENTITY, n)
		f.add(f.prism(_both([[17.5, -20], [23.6, -12], [24, 3], [18, 18]]), 5, 9, 1.0, true), f.slot(4), Transform3D.IDENTITY, n)
		for i in 4:   # placas de la espalda
			var z := -9.0 + i * 10.5
			var s := 1.0 - i * 0.17
			f.add(f.prism(_both([[11 * s, z - 5], [13 * s, z + 2], [5 * s, z + 7]]), 21, 26.5 - i * 1.2, 1.6, true), plate, Transform3D.IDENTITY, n)
			f.add(f.prism(_both([[1.2, z - 4], [2.0, z + 3], [0.3, z + 13]]), 24, 35 - i * 3.0, 1.0, true), bone, Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), n)
			put(n, f.box(17 * s, 1.0, 1.1, 0.3), f.slot(0), 0, 23.6 - i, z + 7.4, Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			for i in 3:   # hombrera
				var blade := _poly([[-8 + i, -13], [6 - i, -11], [9 - i * 1.5, 3], [3, 17 - i * 2], [-7 + i, 9]], s)
				f.add(f.prism(blade, 0, 4.5, 1.5, true), plate if i != 1 else bone, Transform3D(Basis(Vector3.BACK, -s * (0.42 - i * 0.08)), Vector3(s * (20 - i * 1.5), 14 + i * 4.2, -7 + i * 2.5) * S), n)
			f.add(f.tube(2.6, 0.2, 24, 10), bone, Transform3D(Basis(Vector3(1, 0, s * 0.5).normalized(), 1.25), Vector3(s * 25, 22, 10) * S), n)
			f.add(f.tube(2.0, 0.2, 17, 10), bone, Transform3D(Basis(Vector3(1, 0, s * 0.8).normalized(), 1.2), Vector3(s * 28, 17, 2) * S), n)
			put(n, f.box(1.2, 1.4, 17, 0.4), f.slot(0), s * 15.6, 17.8, 4, Basis(Vector3.UP, -s * 0.12), false)
		var wide := 1.0 if _skin["necks"].size() > 1 else 1.18
		for side: float in _skin["necks"]:   # bocas de los cuellos
			var pose := Transform3D(Forge.span(Vector3.ZERO, lean(side)).basis, socket(side) * S)
			f.add(f.tube(12.5 * wide, 11.0 * wide, 9, 20), bone, pose, n)
			f.add(f.ring(11.2 * wide, 1.5, 28), f.slot(5), pose * Transform3D(Basis.IDENTITY, Vector3(0, 4.6, 0) * S), n)
			f.add(f.ring(10.0 * wide, 0.8, 28), f.slot(0), pose * Transform3D(Basis.IDENTITY, Vector3(0, 5.8, 0) * S), n, false)


## Compuerta: las dos mitades de la carta se abren como las de un hangar.
class Gate extends Body:
	const HOLE := Vector2(26.5, 37.5)
	const DEEP := 74.0
	var _cut: Array = []
	var _spot: Vector2                 # sitio en la mesa, aunque el dragon este girado
	var _shaft: Node3D
	var _rim: Node3D
	var _leaves := []                  # [bisagra, lado, dorso, ilustracion]
	var _lamp: OmniLight3D
	var _steam: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, skin: Dictionary, ends: float) -> void:
		super(forge, card, skin, ends)
		var home := spot()
		var here := f.root.transform * home / S
		_spot = Vector2(here.x + Forge.CENTER_X, here.z)
		_leds = f.lamp_paint(skin["leds"], skin["glow"])
		_torso = _model("chest", _build_torso, [_leds, null, f.metal.callv(skin["plate"]), f.metal.callv(skin["bone"]), dark(), chrome()])
		_shaft = f.model(["k29 shaft"], _build_shaft, Transform3D(Basis.IDENTITY, home), null, [_leds])
		_rim = f.model(["k29 rim"], _build_rim, Transform3D(Basis.IDENTITY, home), null, [_leds])
		for s: float in [-1.0, 1.0]:
			var hinge := f.hub(home + Vector3(s * 25, 0.5, 0) * S)
			var paint: ShaderMaterial = f.paint(SLICE, {"art": skin["art"]})
			var half := piece(_half(s), paint, hinge)
			half.position = Vector3(-s * 25, 0, 0) * S
			_leaves.append([hinge, s, f.model(["k29 leaf", s], _build_leaf.bind(s), Transform3D.IDENTITY, hinge, [_leds]), paint])
		_lamp = f.lamp(home + Vector3(0, -10, 0) * S, tone, 0.0, 1.3)
		_steam = smoke(46, home + Vector3(0, 2, 0) * S, {"tone": tone.lerp(Color(0.6, 0.68, 0.78), 0.75), "ring": 26.0, "until": 0.45, "life": 0.8, "climb": 16.0, "drift": 46.0, "size": 30.0, "power": 0.22})


	static func _half(s: float) -> PackedVector2Array:
		var a := minf(s * 25, 0.0)
		return PackedVector2Array([Vector2(a, -36), Vector2(a + 25, -36), Vector2(a + 25, 36), Vector2(a, 36)])


	func _build_shaft(n: Node3D) -> void:
		var edge := Forge.octagon(HOLE.x, HOLE.y, HOLE.x * 0.29)
		f.add(f.well(edge, DEEP), f.metal(Color(0.20, 0.25, 0.33), 0.5, 0.8), Transform3D.IDENTITY, n)
		f.add(f.prism(edge, -DEEP - 2.0, -DEEP), f.metal(Color(0.10, 0.13, 0.18), 0.6, 1.0), Transform3D.IDENTITY, n)
		for k: float in [0.16, 0.42, 0.7]:
			f.add(f.frame(Forge.octagon(HOLE.x + 0.3, HOLE.y + 0.3, 7.7), Forge.octagon(HOLE.x - 0.9, HOLE.y - 0.9, 7.4), -DEEP * k - 0.9, -DEEP * k + 0.9, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			for z: float in [-20.0, 0.0, 20.0]: put(n, f.box(2.2, DEEP, 4, 0.6), steel(), s * (HOLE.x - 1.0), -DEEP / 2, z)


	func _build_rim(n: Node3D) -> void:
		var edge := Forge.octagon(HOLE.x, HOLE.y, HOLE.x * 0.29)
		f.add(f.frame(Forge.octagon(34, 43.5, 7), edge, -3, 3.6, 1.2), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(28.4, 39.0, 8.3), Forge.octagon(27.6, 38.2, 8.0), 3.0, 4.2, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(3.6, 4.0, 60, 1.2), dark(), s * 31.4, 3.2, 0)
			for z: float in [-26.0, 0.0, 26.0]: f.rod(Vector3(s * 28.6, 5, z - 5) * S, Vector3(s * 28.6, 5, z + 5) * S, 2.3, chrome(), n)
			for z: float in [-41.2, 41.2]: stripes(n, s * 11, 3.8, z, 20, 2.6, Basis.IDENTITY)
			for z: float in [-39.0, 39.0]: stud(Vector3(s * 30, 3.2, z) * S, 1.5, n)


	## Dorso de una hoja, desde su bisagra.
	func _build_leaf(n: Node3D, s: float) -> void:
		put(n, f.box(24.6, 1.8, 71.4, 0.5), dark(), -s * 12.5, -1.6, 0)
		for z: float in [-24.0, 0.0, 24.0]: put(n, f.box(20, 1.6, 4.5, 0.6), steel(), -s * 12.5, -2.9, z)
		put(n, f.box(1.6, 2.4, 70, 0.4), f.slot(0), -s * 24.4, -1.2, 0, Basis.IDENTITY, false)


	func move(t: float, left: float, fallen: bool) -> void:
		# Las hojas esperan a que la carta, alzada al declarar el ataque, se pose (settle, en la capa de estrellas).
		var open := swell(t, 0.10, 0.28, _ends - 0.38, _ends - 0.12)
		up = land(t, 0.19, 0.51, 0.6) * (1.0 - smoothstep(_ends - 0.60, _ends - 0.32, t)) * left
		# Si el ataque se anula, se cierra; si su carta cae, el hueco se encoge y las hojas se deshacen.
		if not fallen: open *= smoothstep(0.0, 0.5, left)
		var small := left if fallen else 1.0
		_dig(HOLE * small if open > 0.01 and small > 0.02 else Vector2.ZERO)
		var shrunk := Basis.from_scale(Vector3(maxf(small, 0.01), 1, maxf(small, 0.01)))
		for part: Node3D in [_shaft, _rim]:
			part.visible = not _cut.is_empty()
			part.basis = shrunk
		_rim.position.y = lerpf(-4.6, 0, smoothstep(0.0, 0.3, open)) * S
		for leaf: Array in _leaves:
			leaf[0].visible = open > 0.004 and small > 0.5
			leaf[0].basis = Basis(Vector3.BACK, -leaf[1] * 1.92 * smoothstep(0.1, 1.0, open))
			leaf[2].visible = open > 0.03 and not fallen
			leaf[3].set_shader_parameter("dim", lerpf(f.shade(), 0.9, open))
			leaf[3].set_shader_parameter("gone", (1.0 - small) * 2.0)
		_lamp.light_energy = 0.5 * open * small
		_leds.set_shader_parameter("power", float(_skin["glow"]) * open)
		tune(_steam, {"t": t - 0.12})
		base = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.86, 1.06, up)), spot(0, 3, lerpf(-66, 3, up)))
		_torso.transform = base
		_torso.visible = _shaft.visible


	## Hueco de la mesa de ese tamaño (semilados); cero, sin hueco.
	func _dig(size: Vector2) -> void:
		if not _cut.is_empty() and Vector2(_cut[2], _cut[3]) == size: return
		if not _cut.is_empty(): f.fill(_cut)
		_cut = f.cut(_spot.x, _spot.y, size.x, size.y) if size != Vector2.ZERO else []


	func close() -> void:
		super()
		_dig(Vector2.ZERO)


## Cuerpo de luz: aparece por cubos, de abajo arriba, y el frente brilla.
class Light extends Body:
	const LINKS := 13                  # anillos de la cola
	const TALL := 112.0                # hasta donde llega el frente: por encima de las alas
	## `level`: lo que esta por debajo ya es de metal.
	const FORMED := """
uniform float level = 999.0;
uniform vec3 beam : source_color = vec3(0.35, 0.75, 1.0);
varying vec3 whole;
"""
	const CELLS := """	vec3 cell = floor(whole / 3.4);
	float turn = cell.y * 3.4 + 15.0 * fract(sin(dot(cell, vec3(12.9, 78.2, 37.7))) * 437.5);
	if (turn > level) discard;
"""
	const WHOLE := "whole = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;"
	const LEDS := "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nuniform vec3 tone : source_color;\nuniform float power = 1.0;" + FORMED + "void vertex() { " + WHOLE + " }\nvoid fragment() {\n" + CELLS + "	ALBEDO = tone * power;\n}"
	## Membrana de las alas: cuadricula de luz.
	const SKIN := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 1.0;
uniform float t = 0.0;
varying vec3 at;
void vertex() { at = VERTEX * 100.0; }
void fragment() {
	vec2 g = abs(fract(at.xz / 7.0) - 0.5);
	float line = smoothstep(0.44, 0.49, max(g.x, g.y));
	float sweep = 0.7 + 0.3 * sin(length(at.xz) * 0.16 - t * 9.0);
	ALBEDO = tone * tone * (0.30 + 0.75 * line) * sweep * power;
	ALPHA = 0.55 * power;
}
"""
	var _metals := []                  # todo lo que se forma por cubos
	var _legs: Node3D
	var _wings := []                   # [ala, lado]
	var _webs := []
	var _tail := []
	var _tip: Node3D
	var _dust: MultiMeshInstance3D
	var _frame: MeshInstance3D


	func _init(forge: Forge, card: Vector2, skin: Dictionary, ends: float) -> void:
		super(forge, card, skin, ends)
		_leds = f.paint(LEDS, {"tone": skin["leds"], "power": skin["glow"]})
		_metals.append(_leds)
		var own := [_leds, null, _formed.callv(skin["plate"]), _formed.callv(skin["bone"]), _formed(Forge.DARK, 0.3, 0.4, 0.9), _formed(Forge.CHROME, 0.15, 0.2, 1.0)]
		_torso = _model("chest", _build_torso, own)
		_legs = _model("legs", _build_legs, own)
		_legs.position = spot(0, 0, 0.5)
		_tip = _model("tip", _build_tip, own)
		for s: float in [-1.0, 1.0]:
			var web := f.paint(SKIN, {"tone": tone})
			_webs.append(web)
			var with := own.duplicate()
			with[1] = web
			_wings.append([_model("wing %d" % int(s), _build_wing.bind(s), with), s])
		_dust = cubes(RISE, 170, shades(tone), {"shape": Vector3(26, 37, 84), "on": 0.0}, spot(0, 0, 2))
		_frame = outline(card, tone, Vector2(40, 51), 1.6)


	func _formed(color: Color, rough: float, wear: float, shine: float) -> ShaderMaterial:
		var code := Forge.METAL.replace("varying vec3 at;", "varying vec3 at;" + FORMED).replace("{ at = VERTEX; }", "{ at = VERTEX; " + WHOLE + " }")
		code = code.replace("void fragment() {", "void fragment() {\n" + CELLS).replace("	SPECULAR = 0.6;", "	SPECULAR = 0.6;\n	EMISSION = beam * smoothstep(16.0, 0.0, level - turn) * 1.5;")
		var out := f.paint(code, {"tone": color, "rough": rough, "wear": wear, "metal": shine, "beam": tone})
		_metals.append(out)
		return out


	func grow_tail(link: Callable) -> void:
		for i in LINKS: _tail.append(link.call())


	func _build_legs(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var hip := Transform3D(Basis(Vector3.UP, s * 0.25), Vector3(s * 24, 0, 22) * S)
			f.add(f.prism(_poly([[-7, -12], [6, -14], [10, 0], [7, 14], [-5, 12]], s), 0, 15, 4.0, true), f.slot(2), hip, n)
			f.add(f.prism(_poly([[-4, -10], [4, -11], [6, 2], [2, 9], [-4, 7]], s), 13, 18, 1.8, true), f.slot(3), hip, n)
			f.add(f.prism(_poly([[-6, -7], [6, -8], [6, 8], [-5, 8]], s), 0, 7, 2.0, true), f.slot(2), Transform3D(Basis.IDENTITY, Vector3(s * 29, 0, 4) * S), n)
			for k in 3:
				f.add(f.tube(2.1, 0.2, 11, 8), f.slot(3), Transform3D(Basis(Vector3.UP, -s * (k - 1) * 0.3) * Basis(Vector3.RIGHT, -PI / 2 - 0.25), Vector3(s * (25 + k * 4.4), 3, -8) * S), n)


	func _build_tip(n: Node3D) -> void:
		f.add(f.prism(PackedVector2Array([Vector2(0, -4), Vector2(9, 6), Vector2(2.4, 7), Vector2(0, 24), Vector2(-2.4, 7), Vector2(-9, 6)]), -1.6, 1.6, 1.0, true), f.slot(3), Transform3D.IDENTITY, n)


	## Ala abierta hacia su lado, con el hombro en el origen: brazo, cuatro dedos y membrana (slot 1).
	func _build_wing(n: Node3D, s: float) -> void:
		var elbow := Vector3(s * 34, 16, 14)
		var wrist := Vector3(s * 58, 24, -10)
		var tips := [Vector3(s * 118, 16, -2), Vector3(s * 112, 11, 30), Vector3(s * 88, 7, 54), Vector3(s * 54, 4, 62)]
		var low := Vector3(s * 14, 1, 42)
		_bone(n, Vector3.ZERO, elbow, 6.4, 5.0)
		_bone(n, elbow, wrist, 5.4, 4.0)
		for q: Array in [[Vector3.ZERO, 7.4], [elbow, 6.4], [wrist, 5.6]]: f.add(ball(q[1], 16), f.slot(3), Transform3D(Basis.IDENTITY, q[0] * S), n)
		for tip: Vector3 in tips:
			_bone(n, wrist, tip, 3.4, 0.5)
			f.add(ball(3.0, 12), f.slot(3), Transform3D(Basis.IDENTITY, wrist.lerp(tip, 0.45) * S), n)
		f.add(f.tube(3.4, 0.2, 22, 8), f.slot(3), Transform3D(Basis(Vector3.RIGHT, -PI / 2 + 0.2), (wrist + Vector3(s * 2, 1, -12)) * S), n)
		# Cada paño va de una punta a otra con el borde curvo; los de fuera llevan un canto de luz.
		var web := Forge._start()
		for cloth: Array in [[wrist, tips[0], tips[1], true], [wrist, tips[1], tips[2], true], [wrist, tips[2], tips[3], true],
				[elbow, wrist, tips[3], false], [elbow, tips[3], low, true], [Vector3.ZERO, elbow, low, false]]:
			var last: Vector3 = cloth[1]
			for i in 6:
				var u := (i + 1) / 6.0
				var next: Vector3 = (cloth[1] as Vector3).lerp(cloth[2], u).lerp(cloth[0], 0.16 * sin(u * PI))
				for p: Vector3 in [cloth[0], last, next]:
					web.set_normal(Vector3.UP)
					web.add_vertex(p * S)
				if cloth[3]: f.add(f.tube(0.7, 0.7, (next - last).length() + 0.6, 6), f.slot(0), Forge.span(last * S, next * S), n, false)
				last = next
		f.add(web.commit(), f.slot(1), Transform3D.IDENTITY, n, false)


	func _bone(n: Node3D, a: Vector3, b: Vector3, thick: float, thin: float) -> void:
		f.add(f.tube(thick, thin, (b - a).length(), 12), f.slot(2), Forge.span(a * S, b * S), n)


	func move(t: float, left: float, _fallen: bool) -> void:
		var made := smoothstep(0.04, 0.46, t) * (1.0 - smoothstep(_ends - 0.54, _ends - 0.20, t)) * left
		up = land(t, 0.20, 0.52, 0.6) * (1.0 - smoothstep(_ends - 0.64, _ends - 0.38, t)) * left
		for m: ShaderMaterial in _metals: m.set_shader_parameter("level", lerpf(-2.0, TALL, made))
		base = Transform3D(Basis.from_scale(Vector3(1.08, 1.08 + 0.012 * sin(t * 7.0), 1.08)), spot(0, 2, 6))
		_torso.transform = base
		for part: Node3D in [_torso, _legs]: part.visible = made > 0.01
		_flap(t, land(t, 0.22, 0.56, 1.1) * (1.0 - smoothstep(_ends - 0.62, _ends - 0.38, t)) * left)
		_curl(made)
		tune(_dust, {"t": now, "on": (swell(t, 0.0, 0.10, 0.36, 0.52) + swell(t, _ends - 0.58, _ends - 0.45, _ends - 0.25, _ends - 0.05)) * left})
		Forge.dial(_frame, 1.5 * swell(t, 0.0, 0.12, _ends - 0.5, _ends - 0.2) * left)


	## `spread`: 0 plegadas, 1 abiertas. Dan un golpe de ala al disparar.
	func _flap(t: float, spread: float) -> void:
		var fold := 1.0 - clampf(spread, 0.0, 1.15)
		var beat := 0.10 * sin(t * 5.0) + 0.16 * swell(t, 0.70, 0.80, 0.8, 1.2)
		for wing: Array in _wings:
			var s: float = wing[1]
			var turn := Basis(Vector3.UP, -s * 1.25 * fold) * Basis(Vector3.BACK, s * (0.12 + beat))
			wing[0].transform = Transform3D(turn.scaled_local(Vector3.ONE * lerpf(0.35, 1.0, clampf(spread, 0.01, 1.1))), base * (Vector3(s * 17, 20, 8) * S))
			wing[0].visible = spread > 0.02
		for web: ShaderMaterial in _webs:
			web.set_shader_parameter("power", clampf(spread, 0.0, 1.0))
			web.set_shader_parameter("t", t)


	## La cola se enrosca por un lado de la carta.
	func _curl(made: float) -> void:
		var a: Vector3 = base * (Vector3(0, 9, 30) * S)
		var d := spot(47, 14, 4)
		var b := a + Vector3(2, -2, 34) * S
		var c := d + Vector3(8, 0, 42) * S
		for i in _tail.size():
			var u := (i + 0.5) / _tail.size()
			var p := a.bezier_interpolate(b, c, d, u)
			_tail[i].transform = Forge.span(p, a.bezier_interpolate(b, c, d, u + 0.03))
			_tail[i].position = p
			_tail[i].scale = Vector3.ONE * lerpf(1.0, 0.42, u)
			_tail[i].visible = made > 0.42 + u * 0.5
		_tip.transform = Transform3D(Basis.looking_at(d - a.bezier_interpolate(b, c, d, 0.94), Vector3.UP, true), d)
		_tip.visible = made > 0.9

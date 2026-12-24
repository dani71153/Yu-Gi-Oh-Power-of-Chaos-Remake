extends RefCounted
## Maquinas de Kaiba que trabajan sobre una casilla (Pen de Kaiba, K15): la turbina de los tifones,
## los brazos que montan un equipo y los escudos de Castle Walls y Reinforcements. El taller comun es
## duel_machine_kaiba.gd; quien las usa, duel_spell_families_kaiba.gd.

const Machine := preload("res://scenes/duel/duel_machine_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S
const ICE := Machine.ICE


# --- turbina -----------------------------------------------------------------------------------

## De-Spell, Mystical Space Typhoon, Remove Trap: un pozo con turbina se abre bajo la carta, el
## remolino la arranca y la retuerce, y sus cubos viajan al cementerio de su dueño.
class Turbine extends Machine:
	const LIFTS := 0.32
	const BREAKS := 1.3                # empieza a deshacerse
	const MELT := 0.38                 # y lo que tarda
	const TRIP := 0.62                 # viaje de cada cubo
	const ENDS := 2.45
	const FUNNEL := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 shape = vec3(16.0, 84.0, 176.0);
uniform float layer = 0.0;
uniform float t = 0.0;
uniform vec3 tone : source_color;
uniform float power = 1.0;
varying vec2 at;
varying float rim;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p, float per) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mod(i.x, per), b = mod(i.x + 1.0, per);
	return mix(mix(h(vec2(a, i.y)), h(vec2(b, i.y)), f.x), mix(h(vec2(a, i.y + 1.0)), h(vec2(b, i.y + 1.0)), f.x), f.y);
}
void vertex() {
	float y = VERTEX.y + 0.5;
	at = vec2(UV.x, y);
	float r = (shape.x + (shape.y - shape.x) * pow(y, 1.7)) * mix(0.45, 1.08, layer) * (1.0 + 0.05 * sin(y * 9.0 + layer * 5.0 - t * 6.0));
	vec2 sway = vec2(sin(y * 5.0 - t * 3.0), cos(y * 4.0 - t * 2.6)) * 6.0 * y;
	NORMAL = normalize(vec3(VERTEX.x, -0.3, VERTEX.z));
	VERTEX = vec3(VERTEX.x * r + sway.x, y * shape.z, VERTEX.z * r + sway.y) * 0.01;
}
void fragment() {
	vec2 p = vec2(at.x + at.y * mix(7.0, 4.0, layer) / 6.2832 + layer * 0.85 - t * mix(1.5, 0.9, layer), at.y - t * 0.35);
	float a = n2(vec2(p.x * 8.0, p.y * 5.0), 8.0) * 0.5 + n2(vec2(p.x * 20.0, p.y * 9.0 + 4.0), 20.0) * 0.3 + n2(vec2(p.x * 48.0, p.y * 14.0), 48.0) * 0.2;
	float cut = mix(0.42, 0.50, layer);
	float s = smoothstep(cut, cut + 0.32, a);
	float hot = smoothstep(cut + 0.2, cut + 0.42, a);
	float side = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float e = smoothstep(0.0, 0.10, at.y) * smoothstep(1.0, 0.72, at.y);
	ALBEDO = min((tone * s * (0.35 + 1.3 * side * side) + vec3(0.8, 0.95, 1.0) * hot * 0.55) * power * e, vec3(0.15));
	ALPHA = 0.0;
}
"""

	var _well: Pit
	var _rotor: Node3D
	var _card: MeshInstance3D
	var _roll := 0.0
	var _funnel: Array = []
	var _coils: Array = []
	var _bolts: Array = []
	var _dust: MultiMeshInstance3D
	var _haze: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _high: OmniLight3D
	var _grave: Array
	var _tomb: Node3D
	var _source: Array


	func _init(forge: Forge, place: Vector2, color: Color, art: Texture2D, roll: float, ground: Texture2D, from: Vector2, tomb: Vector2) -> void:
		super(forge, place, color)
		_roll = roll
		_source = frame_light(from, tone)
		_well = pit(place, 26.0, ground, Vector2(31, 42), 2.4)
		_rotor = f.hub(spot(0, 0, -40))
		f.model(["rotor", tone], _build_rotor, Transform3D.IDENTITY, _rotor)
		for i in 5:
			var u := i / 4.0
			var sleeve := f.add(_sleeve(), f.paint(FUNNEL, {"layer": u, "tone": tone}), Transform3D(Basis.IDENTITY, spot(0, 0, -4)), null, false)
			sleeve.custom_aabb = EVERYWHERE
			_funnel.append(sleeve)
		for i in 5:
			var thread := coil(Vector4(16, 82, 6, 172), 1.0, 0.24 + 0.12 * (i % 2), tone if i % 2 else ICE)
			thread.position = spot()
			_coils.append(thread)
		for i in 3:
			var g := i * TAU / 3 + 0.6
			_bolts.append(bolt(spot(cos(g) * 34, sin(g) * 30, 70 + 14 * i), spot(cos(g) * (60 + 7 * i), sin(g) * 46, 0.5), 7.0, 2.4, tone.lerp(Color.WHITE, 0.3)))
		_dust = cubes(WHIRL, 130, Machine.shades(tone), {"power": 0.6}, spot())
		_haze = smoke(26, spot(0, 0, 2), {"ring": 44.0, "climb": 16.0, "drift": 26.0, "size": 46.0, "loops": true, "until": 1.25, "life": 0.7, "power": 0.24, "tone": Color(0.16, 0.34, 0.52).lerp(tone, 0.2)})
		_card = f.card(art)
		Machine.tune(_card, {"edge": tone})
		var tones := Array(Digital.palette(art))
		var seeds := []
		f._rng.seed = 12
		for i in tones.size(): seeds.append(Color((i % Digital.COLUMNS + 0.5) / Digital.COLUMNS, (i / Digital.COLUMNS + 0.5) / Digital.ROWS, f._rng.randf(), f._rng.randf()))
		_bits = cubes(VOYAGE, tones.size(), tones, {"power": 0.8, "melt": MELT, "trip": TRIP, "goal": Forge.place(tomb.x, tomb.y, 3) / S}, Vector3.ZERO, seeds)
		_halo = f.halo(spot(0, 0, 4), 130, tone, 0.0)
		_high = f.lamp(spot(0, 0, 90), tone, 0.0, 2.6)
		_tomb = f.model(["tomb"], func(n: Node3D) -> void:
			f.add(f.frame(Forge.octagon(29, 40, 5), Forge.octagon(26.5, 37.5, 4), 0.2, 2.4, 0.5), f.metal(Forge.STEEL, 0.25), Transform3D.IDENTITY, n), Transform3D(Basis.IDENTITY, Forge.place(tomb.x, tomb.y)))
		_grave = [f.add(f.frame(Forge.octagon(26.3, 37.3, 4), Forge.octagon(25.3, 36.3, 4), 0.3, 1.5, 0.1), f.ray_paint(tone), Transform3D(Basis.IDENTITY, Forge.place(tomb.x, tomb.y)), null, false),
			f.halo(Forge.place(tomb.x, tomb.y, 6), 120, tone, 0.0), f.lamp(Forge.place(tomb.x, tomb.y, 20), tone, 0.0, 1.2)]
		pose(0.0)


	func _sleeve() -> Mesh:
		return f._kept(["sleeve"], func() -> Mesh:
			var mesh := CylinderMesh.new()
			mesh.top_radius = 1.0
			mesh.bottom_radius = 1.0
			mesh.height = 1.0
			mesh.radial_segments = 56
			mesh.rings = 22
			mesh.cap_top = false
			mesh.cap_bottom = false
			return mesh)


	func _build_rotor(n: Node3D) -> void:
		f.add(f.ring(27, 2.6), f.metal(Forge.STEEL, 0.22, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 0.03, 0)), n)
		f.add(f.ring(23.4, 0.7), f.glow(tone, 2.6), Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0)), n, false)
		for part: Array in [[Forge.SHELL, 1.0], [Forge.DARK, -1.0]]:
			var tool := Forge._start()
			for i in 9:
				var rows := []
				for q in 9:
					var u := q / 8.0
					var r := lerpf(6.0, 24.0, u)
					var a := TAU * i / 9.0 + u * 0.55
					var half := lerpf(0.20, 0.27, u)
					var tilt := lerpf(9.0, 5.0, u) * 0.5
					rows.append([Vector3(cos(a - half) * r, tilt, sin(a - half) * r) * S, Vector3(cos(a + half) * r, -tilt, sin(a + half) * r) * S])
				for q in 8:
					var quad := [rows[q][0], rows[q + 1][0], rows[q + 1][1], rows[q][1]]
					Forge.face(tool, quad, Forge._toward(quad, Vector3(0, part[1], 0)))
			f.add(tool.commit(), f.metal(part[0], 0.24, 0.35), Transform3D.IDENTITY, n)
		f.add(f.tube(7, 6, 9), f.metal(Forge.STEEL, 0.25), Transform3D.IDENTITY, n)
		f.add(f.tube(5.5, 0.5, 6), f.metal(Forge.SHELL, 0.18, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.075, 0)), n)
		f.add(f.ring(6.2, 0.6), f.glow(ICE, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 0.046, 0)), n, false)


	func pose(go: float) -> void:
		f.set_power(Machine.swell(go, 0.0, 0.25, 2.1, ENDS))
		Machine.dial_frame(_source, Machine.swell(go, 0.0, 0.15, 1.4, 2.0))
		_well.pose(Machine.swell(go, 0.06, 0.40, 1.95, 2.35), 0.8 + 0.5 * Machine.swell(go, 0.4, 0.8, 1.4, 1.9))
		_rotor.visible = _well.node.visible
		_rotor.position.y = lerpf(-46, -14.3, Machine.ramp(go, 0.16, 0.48) * (1.0 - Machine.ramp(go, 1.75, 2.1))) * S
		_rotor.rotation.y = -(4.0 * go + 9.0 * maxf(go - 0.25, 0.0) - 6.0 * maxf(go - 1.6, 0.0))
		var wind := Machine.swell(go, 0.32, 0.72, 1.35, 1.85)
		for sleeve: MeshInstance3D in _funnel:
			sleeve.visible = wind > 0.01
			Machine.tune(sleeve, {"t": go * 1.1, "power": 0.75 * wind, "shape": Vector3(16, 30.0 + 54.0 * wind, 60.0 + 116.0 * wind)})
		for i in _coils.size():
			Forge.dial(_coils[i], 0.8 * wind)
			_coils[i].rotation.y = i * TAU / 5 - go * 7.0
			Machine.tune(_coils[i], {"shape": Vector4(16, 30.0 + 52.0 * wind, 6, 40.0 + 132.0 * wind)})
		for i in _bolts.size():
			Machine.tune(_bolts[i], {"t": go})
			Forge.dial(_bolts[i], 0.7 * wind * float(sin(go * 23.0 + i * 2.0) > -0.2))
		Machine.tune(_dust, {"t": go, "on": wind, "shape": Vector3(24, 40.0 + 52.0 * wind, 175)})
		_dust.visible = wind > 0.01
		Machine.tune(_haze, {"t": go - 0.25})
		Forge.dial(_halo, 0.35 * Machine.swell(go, 0.2, 0.5, 1.7, 2.1))
		_high.light_energy = 0.6 * wind
		_pose_card(go)
		var arrives := Machine.swell(go, BREAKS + 0.3, BREAKS + 0.55, 2.15, ENDS)
		_tomb.position.y = -2.6 * S * (1.0 - arrives)
		Forge.dial(_grave[0], 2.4 * arrives)
		Forge.dial(_grave[1], 0.5 * arrives)
		_grave[2].light_energy = 1.2 * arrives


	func _pose_card(go: float) -> void:
		var up := Machine.ramp(go, LIFTS, 0.95)
		var gone := clampf((go - BREAKS) / MELT, 0.0, 1.0)
		_card.visible = gone < 1.0
		var shake := Vector2(sin(go * 41.0), cos(go * 37.0)) * 1.4 * Machine.swell(go, 0.16, 0.3, LIFTS + 0.1, 0.6)
		var lean := Basis(Vector3.BACK, -0.30 * up + 0.12 * sin(go * 9.0) * up) * Basis(Vector3.RIGHT, 0.80 * up)
		# Una vuelta y media en el aire; la del rival acaba de pie, como la propia.
		var turn := lerpf(_roll, TAU, up) if _roll > 0.0 else TAU * up
		var pose := Basis(Vector3.UP, 0.0) * lean * Basis(Vector3.UP, -turn)
		var here := spot(shake.x + 6.0 * sin(go * 5.0) * up, shake.y, 0.4 + 86.0 * up + 3.0 * sin(go * 11.0) * up)
		_card.transform = Transform3D(pose, here)
		var wrung := 0.021 * Machine.ramp(go, 0.55, 1.15) * (0.85 + 0.15 * sin(go * 13.0))
		Machine.tune(_card, {"still": 1.0 - Machine.ramp(go, 0.2, 0.5), "dim": f.shade(), "twist": wrung, "bend": 0.09 * up, "gone": gone})
		Machine.tune(_bits, {"t": go - BREAKS, "from": here / S, "pose": pose})
		_bits.visible = go > BREAKS


# --- brazos ------------------------------------------------------------------------------------

## Los equipos: dos brazos roboticos salen de los lados, cierran una armadura sobre el monstruo y la
## sueldan. `u` 0-1 es el trabajo; `go`, los segundos desde que la armadura se enciende.
class Arms extends Machine:
	const UPPER := 66.0
	const LOWER := 58.0
	const HAND := 31.0
	const MAST := -128.0               # hombro plegado bajo la mesa
	const LOCKS := 0.60                # las dos mitades se cierran
	const WELDS := Vector2(0.70, 0.90)
	const ENDS := 1.45

	var _arms: Array = []
	var _half: Vector2                 # semilados de la carta, segun este de pie o tumbada
	var _strips: ShaderMaterial
	var _seam: ShaderMaterial
	var _outline: MeshInstance3D
	var _lamps: Array = []
	var _bolts: Array = []
	var _motes: MultiMeshInstance3D
	var _flash: MeshInstance3D
	var _source: Array


	## `free`: por cada lado, si la casilla vecina esta libre para abrir el pozo.
	func _init(forge: Forge, place: Vector2, color: Color, lying: bool, free: Array, ground: Texture2D, from: Vector2) -> void:
		super(forge, place, color)
		_half = Vector2(36.6, 25.6) if lying else Vector2(25.6, 36.6)
		_strips = f.lamp_paint(tone, 1.2)
		_seam = f.lamp_paint(Color(1.0, 0.5, 0.12), 0.0)
		_source = frame_light(from, tone)
		for i in 2: _arms.append(_make_arm(-1.0 if i == 0 else 1.0, free[i], ground))
		_outline = f.add(f.frame(Forge.octagon(_half.x + 13, _half.y + 13, 14), Forge.octagon(_half.x + 12, _half.y + 12, 13.6), 0.2, 1.2, 0.1), f.ray_paint(tone), Transform3D(Basis.IDENTITY, spot()), null, false)
		for i in 4:
			var sx := -1.0 if i % 2 else 1.0
			var sy := -1.0 if i < 2 else 1.0
			_lamps.append(f.lamp(spot(sx * (_half.x + 18), sy * (_half.y + 14), 16), tone, 0.0, 0.8))
			_bolts.append(bolt(spot(sx * (_half.x + 5), sy * (_half.y + 3), 10), spot(sx * (_half.x + 26), sy * (_half.y - 16.0 + 22.0 * i / 3.0), 0.5), 5.0, 2.4))
		_motes = cubes(RISE, 80, Machine.shades(tone), {"shape": Vector3(_half.x + 9, _half.y + 9, 95)}, spot())
		_flash = f.halo(spot(0, 0, 14), 210, tone, 0.0)
		pose(0.0, -1.0)


	func _make_arm(side: float, roomy: bool, ground: Texture2D) -> Dictionary:
		# Con la casilla vecina ocupada, el brazo sale del nudo de metal entre casillas.
		var low := 1.0 if at.y > 300.0 else -1.0
		var foot := Vector2(at.x + side * 78.0, 300.0 + 60.0 * low) if roomy else Vector2(at.x + side * 39.0, 300.0 + 110.0 * low)
		var size := 1.0 if roomy else 0.66
		var arm := {"side": side, "foot": foot, "roomy": roomy, "pit": pit(foot, 30.0, ground, Vector2(31, 42) if roomy else Vector2(13, 13))}
		arm["base"] = f.model(["arm base", tone], _build_base, Transform3D(Basis.IDENTITY.scaled(Vector3(size, 1, size)), Forge.place(foot.x, foot.y)))
		arm["upper"] = f.model(["limb", UPPER, 15.0, tone], _build_limb.bind(UPPER, 15.0))
		arm["lower"] = f.model(["limb", LOWER, 11.5, tone], _build_limb.bind(LOWER, 11.5))
		arm["wrist"] = f.model(["wrist", tone], _build_wrist)
		arm["grip"] = f.model(["grip"], _build_grip, Transform3D.IDENTITY, arm["wrist"])
		arm["torch"] = f.model(["torch"], _build_torch, Transform3D.IDENTITY, arm["wrist"])
		arm["plate"] = f.model(["plate", side, _half], _build_plate.bind(side), Transform3D.IDENTITY, null, [_strips, _seam])
		arm["halo"] = f.halo(Vector3.ZERO, 36, Color(0.75, 0.9, 1.0), 0.0)
		arm["warm"] = f.halo(Vector3.ZERO, 120, Color(1.0, 0.5, 0.2), 0.0)
		arm["lamp"] = f.lamp(Vector3.ZERO, Color(0.75, 0.88, 1.0), 0.0, 1.6)
		var seam := _seam_of(side)
		arm["sparks"] = sparks(150, seam, {"loops": true, "life": 0.38, "reach": 74.0, "fall": 46.0, "spread": 0.75, "way": Vector3(-side * 0.2, 0.7, side * -0.3), "wide": 0.4})
		arm["fumes"] = smoke(12, seam, {"loops": true, "life": 0.7, "size": 26.0, "climb": 60.0, "drift": 10.0, "power": 0.16})
		return arm


	## Punto que suelda cada brazo: el izquierdo la junta de abajo y el derecho la de arriba.
	func _seam_of(side: float) -> Vector3:
		return spot(side * 1.5, -side * (_half.y + 3.9), 8.5)


	func _build_base(n: Node3D) -> void:
		f.add(f.tube(25, 25, 6), f.metal(Forge.DARK, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, -24, 0) * S), n)
		f.add(f.ring(23, 0.8), f.glow(tone, 2.0), Transform3D(Basis.IDENTITY, Vector3(0, -20, 0) * S), n, false)
		f.add(f.prism(Forge.ngon(19, 8, PI / 8), 0, 14, 3), f.metal(Forge.STEEL, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, -21, 0) * S), n)
		f.add(f.tube(14, 11, 12), f.metal(Forge.DARK, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, -4, 0) * S), n)
		for i in 8: stud(Vector3(cos(i * TAU / 8) * 21.5, -21, sin(i * TAU / 8) * 21.5) * S, 1.6, n)


	## Eje a lo ancho (X) de una articulacion.
	func _build_hinge(n: Node3D, place: Vector3, radius: float, wide: float, color: Color) -> void:
		var a := Vector3(wide * 0.5 * S, 0, 0)
		f.rod(place - a, place + a, radius, f.metal(Forge.DARK, 0.3), n)
		f.rod(place - a * 1.12, place + a * 1.12, radius * 0.62, f.metal(Forge.SHELL, 0.22, 0.2), n)
		f.rod(place - a * 1.16, place + a * 1.16, radius * 0.30, f.glow(color, 2.2), n)
		for s: float in [-1.0, 1.0]: f.rod(place + a * s * 0.72, place + a * s * 0.86, radius * 1.14, f.metal(Forge.STEEL, 0.25, 0.3), n)


	## Tramo de brazo a lo largo de Z, con la carcasa hacia Y y la articulacion en el origen.
	func _build_limb(n: Node3D, long: float, w: float) -> void:
		var lay := func(wide: float, deep: float, from: float, to: float, off: float, material: Material, taper := 1.0) -> void:
			var a := wide / 2.0
			var b := a * taper
			f.add(f.prism(PackedVector2Array([Vector2(-a, from + 2), Vector2(-a + 2, from), Vector2(a - 2, from), Vector2(a, from + 2), Vector2(b, to - 2), Vector2(b - 2, to), Vector2(-b + 2, to), Vector2(-b, to - 2)]),
				off - deep / 2, off + deep / 2, minf(1.1, deep * 0.4), true), material, Transform3D.IDENTITY, n)
		lay.call(w * 0.62, w * 0.62, 0.0, long, 0.0, f.metal(Forge.DARK, 0.35, 0.6))
		lay.call(w, w * 0.42, long * 0.16, long * 0.88, w * 0.36, f.metal(Forge.SHELL, 0.26, 0.45, 0.75), 0.82)
		lay.call(maxf(w * 0.5, 5.0), 0.8, long * 0.24, long * 0.62, w * 0.60, f.metal(Forge.RUBBER, 0.6, 0.2, 0.2))
		f.add(f.box(w * 0.16, 1.0, long * 0.30, 0.2), f.glow(tone, 2.4), Transform3D(Basis.IDENTITY, Vector3(0, w * 0.62, long * 0.43) * S), n, false)
		for s: float in [-1.0, 1.0]:
			var side := Vector3(w * 0.50 * s, 0, 0) * S
			f.rod(side + Vector3(0, 0, 0.06), side + Vector3(0, 0, long * 0.55) * S, w * 0.12, f.metal(Forge.STEEL, 0.2, 0.2), n)
			f.rod(side + Vector3(0, 0, long * 0.5) * S, side + Vector3(0, 0, long * S - 0.05), w * 0.07, f.metal(Forge.CHROME, 0.1, 0.0, 1.0), n)
			for k: float in [0.3, 0.72]: f.rod(Vector3(s * w * 0.3, w * 0.56, long * k) * S, Vector3(s * w * 0.3, w * 0.66, long * k) * S, 1.1, f.metal(Forge.CHROME, 0.2, 0.1), n)
		var cable := []
		for i in 13:
			var u := i / 12.0
			cable.append(Vector3(w * 0.72 * (1.0 + 0.4 * sin(PI * u)), w * 0.2 + 6.0 * sin(PI * u), long * u) * S)
		f.add(Forge.hose(cable, 1.1), f.metal(Forge.RUBBER, 0.45, 0.1, 0.1), Transform3D.IDENTITY, n)
		_build_hinge(n, Vector3.ZERO, w * 0.58, w * 1.7, tone)


	func _build_wrist(n: Node3D) -> void:
		_build_hinge(n, Vector3.ZERO, 5.0, 14, Machine.AMBER)
		f.rod(Vector3.ZERO, Vector3(0, 0, 0.13), 4.6, f.metal(Forge.DARK, 0.3), n)


	## Pinza a lo largo de Z; la punta queda a HAND.
	func _build_grip(n: Node3D) -> void:
		f.add(f.box(26, 6, 6, 1.2), f.metal(Forge.SHELL, 0.25), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.12)), n)
		for s: float in [-1.0, 1.0]:
			f.add(f.box(4.4, 3.4, 20, 1.0), f.metal(Forge.STEEL, 0.25), Transform3D(Basis(Vector3.UP, -s * 0.10), Vector3(s * 9.5, 0, 22) * S), n)
			f.add(f.box(5.4, 4.2, 7, 1.0), f.metal(Forge.RUBBER, 0.6, 0.1, 0.1), Transform3D(Basis.IDENTITY, Vector3(s * 8.5, 0, 31) * S), n)


	func _build_torch(n: Node3D) -> void:
		for part: Array in [[0.0, 0.45, 4.2, f.metal(Forge.SHELL, 0.25)], [0.40, 0.52, 4.8, f.metal(Forge.DARK, 0.3)], [0.5, 0.80, 2.6, f.metal(Color(0.85, 0.52, 0.25), 0.2)], [0.78, 0.96, 1.4, f.metal(Forge.CHROME, 0.15)]]:
			f.rod(Vector3(0, 0, HAND * float(part[0])) * S, Vector3(0, 0, HAND * float(part[1])) * S, part[2], part[3], n)


	## Media armadura en C alrededor de la carta; el origen es el centro de la carta.
	func _build_plate(n: Node3D, side: float) -> void:
		var w := _half.x
		var h := _half.y
		var lay := func(points: Array, low: float, high: float, bevel: float, material: Material, shadow := true) -> void:
			var poly := PackedVector2Array()
			for p: Array in points: poly.append(Vector2(p[0] * side, p[1]))
			f.add(f.prism(poly, low, high, bevel, true), material, Transform3D.IDENTITY, n, shadow)
		lay.call([[0.25, -h - 7.4], [w - 3.6, -h - 7.4], [w + 7.4, -h + 3.6], [w + 7.4, h - 3.6], [w - 3.6, h + 7.4], [0.25, h + 7.4], [0.25, h], [w - 5.6, h], [w, h - 5.6], [w, 5.6 - h], [w - 5.6, -h], [0.25, -h]], 0.0, 6.5, 1.5, f.metal(Forge.STEEL, 0.26, 0.5))
		for e: float in [-1.0, 1.0]:
			lay.call([[w - 10.6, (h + 8.9) * e], [w - 2.6, (h + 8.9) * e], [w + 8.9, (h - 2.6) * e], [w + 8.9, (h - 14.6) * e], [w + 2.4, (h - 11.6) * e], [w + 2.4, (h - 5.6) * e], [w - 5.1, (h + 1.9) * e], [w - 10.6, (h + 1.9) * e]], 4.0, 10.0, 1.4, f.metal(Forge.SHELL, 0.24, 0.4, 0.8))
			lay.call([[3.5, (h + 6.4) * e], [11.5, (h + 6.4) * e], [11.5, (h + 2.6) * e], [3.5, (h + 2.6) * e]], 6.0, 8.2, 0.6, f.metal(Forge.DARK, 0.35))
			stud(Vector3(side * (w - 1.1), 10, (h - 1.1) * e) * S, 1.7, n)
			lay.call([[1.2, (h + 0.8) * e], [w - 6.0, (h + 0.8) * e], [w - 6.0, (h + 0.1) * e], [1.2, (h + 0.1) * e]], 4.6, 7.0, 0.1, f.slot(0), false)
			lay.call([[0.0, (h + 7.4) * e], [1.3, (h + 7.4) * e], [1.3, h * e], [0.0, h * e]], 3.0, 7.0, 0.1, f.slot(1), false)
		var t := minf(h * 0.55, 20.0)
		lay.call([[w + 2.4, -t], [w + 10.9, -t + 3.0], [w + 10.9, t - 3.0], [w + 2.4, t]], 3.0, 11.0, 1.6, f.metal(Forge.SHELL, 0.24, 0.4, 0.8))
		lay.call([[w + 4.9, 6.0 - t], [w + 8.4, 7.0 - t], [w + 8.4, t - 7.0], [w + 4.9, t - 6.0]], 10.0, 11.6, 0.3, f.metal(Forge.RUBBER, 0.5, 0.1, 0.2))
		var step := (2.0 * t - 17.0) / 4.6
		for i in 5: lay.call([[w + 5.6, 8.5 - t + i * step], [w + 7.7, 8.5 - t + i * step], [w + 7.7, 8.5 - t + (i + 0.6) * step], [w + 5.6, 8.5 - t + (i + 0.6) * step]], 11.0, 12.2, 0.1, f.slot(0), false)
		lay.call([[w + 0.9, 7.6 - h], [w + 0.9, h - 7.6], [w + 0.1, h - 7.6], [w + 0.1, 7.6 - h]], 4.6, 7.0, 0.1, f.slot(0), false)


	func pose(u: float, go: float) -> void:
		var late := maxf(go, 0.0)
		f.set_power(Machine.ramp(u, 0.0, 0.12) * (1.0 - Machine.ramp(late, 1.05, ENDS)))
		Machine.dial_frame(_source, Machine.ramp(u, 0.0, 0.08) * (1.0 - Machine.ramp(late, 0.3, 0.9)))
		var leaving := Machine.ramp(late, 0.05, 0.55)
		var welding := Machine.swell(u, WELDS.x - 0.01, WELDS.x, WELDS.y - 0.01, WELDS.y) if go < 0.0 else 0.0
		for arm: Dictionary in _arms: _pose_arm(arm, u, late, leaving, welding)
		var burst := Machine.swell(late, 0.0, 0.10, 0.18, 0.75) if go >= 0.0 else 0.0
		var lit := (Machine.ramp(late, 0.0, 0.08) if go >= 0.0 else 0.0) * (1.0 - Machine.ramp(late, 0.80, 1.15))
		_strips.set_shader_parameter("power", 0.6 + 0.6 * Machine.ramp(u, LOCKS, LOCKS + 0.04) + 1.4 * lit + 2.0 * burst)
		_seam.set_shader_parameter("power", 3.0 * Machine.ramp(u, WELDS.x, WELDS.y) * (1.0 - Machine.ramp(late, 0.1, 0.7)) + 0.05)
		Forge.dial(_outline, 1.8 * lit)
		var shut := Machine.swell(u, LOCKS - 0.01, LOCKS, LOCKS, LOCKS + 0.07) if go < 0.0 else 0.0
		Forge.dial(_flash, 0.55 * burst + 0.22 * shut)
		for i in 4:
			_lamps[i].light_energy = 0.16 * lit + 0.35 * burst
			Machine.tune(_bolts[i], {"t": late})
			Forge.dial(_bolts[i], 1.0 * lit * float(sin(late * 19.0 + i * 1.7) > 0.1))
		Machine.tune(_motes, {"t": late, "on": lit})
		_motes.visible = lit > 0.01


	## Donde queda el borde por el que se agarra una mitad, con su origen e inclinacion.
	func _edge(side: float, origin: Vector3, lean: float) -> Vector3:
		return origin + Basis(Vector3.BACK, side * lean) * (Vector3(side * (_half.x + 8.5), 7.0, 0) * S)


	func _pose_arm(arm: Dictionary, u: float, late: float, leaving: float, welding: float) -> void:
		var side: float = arm["side"]
		var foot: Vector2 = arm["foot"]
		var roomy: bool = arm["roomy"]
		(arm["pit"] as Pit).pose(Machine.ramp(u, 0.0, 0.14) * (1.0 - Machine.ramp(late, 0.40, 0.72)))
		var rise := Machine.ramp(u, 0.08, 0.34) * (1.0 - leaving)
		# La mitad de armadura: cuelga al salir, se tumba sobre el monstruo y encaja.
		var above := at.x + side * (78.0 if roomy else 39.0)
		var hang := Forge.place(above, at.y, lerpf(-52.0, 118.0, Machine.ramp(u, 0.08, 0.34)))
		var over := spot(side * 27.0, 0, 50)
		var over_edge := _edge(side, over, 0.55)
		var swing := Machine.ramp(u, 0.31, 0.50)
		var shut := Machine.land(u, 0.51, LOCKS, 0.9) if u > 0.51 else 0.0
		var lean := lerpf(lerpf(1.45, 0.55, swing), 0.0, minf(shut, 1.0))
		var edge := hang.lerp(over_edge, swing) + Vector3(0, 0.10 * sin(swing * PI), 0)
		var origin := edge - (_edge(side, Vector3.ZERO, lean))
		if u > 0.51: origin = over.lerp(spot(0, 0, 0.4), shut)
		origin.y -= 14.0 * S * Machine.ramp(late, 0.82, 1.10)   # se funde con la carta
		var plate: Node3D = arm["plate"]
		plate.transform = Transform3D(Basis(Vector3.BACK, side * lean), origin)
		plate.visible = u > 0.06 and late < 1.12
		# La mano: agarra el borde, suelta y pasa a la junta con el soplete.
		var held := _edge(side, origin, lean)
		var held_way := Vector3(-side * 0.62, -0.78, 0.0).normalized()
		var seam := _seam_of(side)
		var seam_way := Vector3(-side * 0.50, -0.80, -side * 0.18).normalized()
		var free := Machine.ramp(u, LOCKS + 0.02, WELDS.x - 0.01)
		var tip := held.lerp(seam + Vector3(sin(u * 260.0) * 0.012, 0, 0) * welding, free) + Vector3(0, 0.26 * sin(free * PI), 0)
		var way := held_way.slerp(seam_way, free)
		var shoulder := Forge.place(foot.x, foot.y, lerpf(MAST, 6.0, rise))
		# Plegado: un mastil recto que entra y sale por el pozo.
		var folded := shoulder + Vector3(0, UPPER + LOWER - 3.0, 0) * S
		var bent := Machine.ramp(u, 0.20, 0.36) * (1.0 - Machine.ramp(late, 0.0, 0.32))
		var wrist := folded.lerp(tip - way * HAND * S, bent)
		way = Vector3(0, 1, -side * 0.02).normalized().slerp(way, bent) if bent < 1.0 else way
		var aim := wrist - shoulder
		var far := clampf(aim.length() / S, absf(UPPER - LOWER) + 1.0, UPPER + LOWER - 0.5)
		wrist = shoulder + aim.normalized() * far * S
		var line := aim.normalized()
		var along := (UPPER * UPPER - LOWER * LOWER + far * far) / (2.0 * far)
		var pole := Vector3(side * 1.0, 0.55, 0.12)
		pole = (pole - line * pole.dot(line)).normalized()
		var elbow := shoulder + (line * along + pole * sqrt(maxf(UPPER * UPPER - along * along, 0.0))) * S
		var shown := late < 0.75
		_lay(arm["upper"], shoulder, elbow, pole)
		_lay(arm["lower"], elbow, wrist, pole)
		var hand: Node3D = arm["wrist"]
		_lay(hand, wrist, wrist + way * S, pole)
		var base: Node3D = arm["base"]
		base.position.y = lerpf(-34.0, 0.0, Machine.ramp(rise, 0.0, 0.8)) * S
		for part: String in ["upper", "lower", "wrist", "base"]: arm[part].visible = shown
		var swap := Machine.ramp(u, LOCKS + 0.02, WELDS.x - 0.02)
		arm["grip"].position.z = -0.24 * swap
		arm["grip"].visible = swap < 0.9
		arm["torch"].position.z = -0.24 * (1.0 - swap)
		arm["torch"].visible = swap > 0.1
		var flicker := 0.7 + 0.3 * sin(u * 900.0 + side) * sin(u * 370.0)
		arm["halo"].position = seam
		arm["warm"].position = seam
		arm["lamp"].position = seam + Vector3(0, 0.16, 0)
		Forge.dial(arm["halo"], 1.5 * welding * flicker)
		Forge.dial(arm["warm"], 0.14 * welding * flicker)
		(arm["lamp"] as OmniLight3D).light_energy = 0.36 * welding * flicker
		# Segundos de soldadura: el tramo dura unos 2,2.
		var spent := (u - WELDS.x) * 2.2 + late
		for item: MultiMeshInstance3D in [arm["sparks"], arm["fumes"]]:
			item.visible = u >= WELDS.x
			Machine.tune(item, {"t": spent, "until": (WELDS.y - WELDS.x) * 2.2})


	## Pone una pieza a lo largo de Z entre dos puntos, con Y hacia `up`.
	static func _lay(node: Node3D, from: Vector3, to: Vector3, up: Vector3) -> void:
		var z := (to - from).normalized()
		var x := up.cross(z).normalized()
		node.transform = Transform3D(Basis(x, z.cross(x), z), from)


# --- escudos -----------------------------------------------------------------------------------

## Castle Walls, Reinforcements y parecidas: tres escudos blindados salen del suelo y un panal de luz
## une sus bordes. Si la carta resta (`down`), el panal se rompe y los escudos se hunden de golpe.
class Shields extends Machine:
	const ENDS := 2.0
	const HEXES := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 shape = vec3(66.0, 104.0, 1.75);    // radio, alto, medio arco
uniform float facing = 0.0;
uniform vec3 tone : source_color;
uniform float power = 1.0;
uniform float shown = 1.0;
uniform float broken = 0.0;
uniform float t = 0.0;
varying vec2 at;
float hexd(vec2 p) { p = abs(p); return max(dot(p, vec2(0.5, 0.8660254)), p.x); }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() {
	at = vec2(UV.x, 1.0 - UV.y);
	float a = mix(-shape.z, shape.z, at.x) + facing;
	float e = at.y * 1.05;
	float r = shape.x * cos(e * 0.75);
	VERTEX = vec3(sin(a) * r, shape.y * sin(e * 1.496), -cos(a) * r * 1.12) * 0.01;
}
void fragment() {
	vec2 p = vec2(at.x, 1.0 - at.y) * vec2(21.6, 5.58) * 1.7;
	vec2 r = vec2(1.0, 1.7320508), q = r * 0.5;
	vec2 a = mod(p, r) - q, b = mod(p - q, r) - q;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 id = floor((p - g) * 7.0);
	float d = 0.5 - hexd(g);
	float n = h(id);
	float line = smoothstep(0.07, 0.015, d);
	float inner = smoothstep(0.0, 0.4, d) * 0.12;
	float pick = step(0.80, h(id + floor(t * 5.0 + n * 4.0))) * 0.35 * smoothstep(0.03, 0.1, d);
	float grow = smoothstep(0.0, 0.12, shown * 1.25 - at.y - n * 0.12);
	float edge = exp(-abs(shown * 1.25 - at.y - 0.06) * 26.0) * step(shown, 0.98);
	float gone = step(broken, n * 0.98 + 0.001);
	float e = smoothstep(0.0, 0.05, at.x) * smoothstep(1.0, 0.95, at.x) * (0.25 + 0.75 * smoothstep(0.0, 1.0, at.y));
	ALBEDO = tone * ((line * 0.75 + inner + pick + smoothstep(0.95, 1.0, at.y) * 1.4) * e * grow * gone + edge * 0.5) * power;
	ALPHA = 0.0;
}
"""

	var _walls: Array = []
	var _dome: MeshInstance3D
	var _slots: ShaderMaterial
	var _lamp: OmniLight3D
	var _dust: MultiMeshInstance3D
	var _debris: MultiMeshInstance3D
	var _frame: Array
	var _down := false


	## `rival`: los escudos miran hacia nosotros y son mas bajos, para no tapar su carta.
	func _init(forge: Forge, place: Vector2, color: Color, rival: bool, down: bool, from: Vector2) -> void:
		super(forge, place, color)
		_down = down
		_frame = frame_light(from, tone)
		_slots = f.lamp_paint(tone, 1.9)
		var tall := 40.0 if rival else 74.0
		for i in 3: _walls.append(_make_wall((i - 1) * 1.02 + (PI if rival else 0.0), 54.0 if i == 1 else 50.0, 50.0, tall, rival))
		var sheet: Mesh = f._kept(["dome"], func() -> Mesh:
			var mesh := PlaneMesh.new()
			mesh.subdivide_width = 47
			mesh.subdivide_depth = 15
			return mesh)
		_dome = f.add(sheet, f.paint(HEXES, {"tone": tone, "shape": Vector3(66, 104.0 * tall / 74.0, 1.75), "facing": PI if rival else 0.0}), Transform3D(Basis.IDENTITY, spot()), null, false)
		_dome.custom_aabb = EVERYWHERE
		_lamp = f.lamp(spot(0, 40.0 if rival else -40.0, 40), tone, 0.0, 1.4)
		_dust = smoke(22, spot(0, 0, 3), {"ring": 56.0, "climb": 22.0, "drift": 14.0, "size": 36.0, "life": 0.8, "until": 0.25, "power": 0.2})
		_debris = sparks(90, spot(0, 0, 40), {"tone": tone, "reach": 110.0, "spread": 1.6, "life": 0.7, "wide": 0.6})
		pose(0.0)


	func _make_wall(angle: float, radius: float, wide: float, tall: float, rival: bool) -> Dictionary:
		var out := Vector3(sin(angle), 0, -cos(angle))
		var side := Vector3(cos(angle), 0, sin(angle))
		var foot := spot(out.x * radius, out.z * radius * 1.12)
		var up := (Vector3.UP * cos(0.22) + out * sin(0.22)).normalized()
		# La cara con las luces mira al jugador: hacia la carta en las propias, hacia fuera en las del rival.
		var face := up.cross(side).normalized()
		if (face.dot(out) > 0.0) != rival: face = -face
		side = up.cross(face)
		var slot := Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), foot)
		var wall := {"foot": foot, "up": up, "face": face, "side": side, "tall": tall, "basis": Basis(side, face, side.cross(face)), "rods": []}
		wall["slot"] = f.model(["shield slot", wide], func(n: Node3D) -> void:
			f.add(f.frame(Forge.octagon(wide * 0.56, 8, 3), Forge.octagon(wide * 0.52, 5, 2), -1, 3.0, 0.8), f.metal(Forge.STEEL, 0.25, 0.4), Transform3D.IDENTITY, n)
			f.add(f.box(wide * 1.04, 0.6, 10, 1), f.metal(Forge.RUBBER, 0.8, 0.1, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0)), n)
			f.add(f.frame(Forge.octagon(wide * 0.525, 5.4, 2), Forge.octagon(wide * 0.51, 4.6, 2), 2, 3.4, 0.1), f.slot(0), Transform3D.IDENTITY, n, false), slot, null, [_slots])
		wall["node"] = f.model(["shield", wide, tall], _build_wall.bind(wide, tall), Transform3D.IDENTITY, null, [_slots])
		if not rival:
			for s: float in [-1.0, 1.0]:
				wall["rods"].append([s, strut(2.3, f.metal(Forge.DARK, 0.25)), strut(1.3, f.metal(Forge.CHROME, 0.1, 0.0, 1.0)), strut(2.8, f.metal(Forge.SHELL, 0.2)),
					f.add(f.prism(Forge.ngon(4.2, 6), 0, 3, 0.8), f.metal(Forge.STEEL, 0.3), Transform3D(Basis.IDENTITY, foot + side * s * 0.085 + face * 0.17))])
		return wall


	## Plancha en el plano XZ: el pie en el origen, la cabeza hacia -Z y las luces hacia Y.
	func _build_wall(n: Node3D, wide: float, tall: float) -> void:
		var a := wide * 0.5
		var matt := 0.36 if tall < 50.0 else 0.0   # los del rival se ven de canto: sin brillo de espejo
		var trim := f.metal(Forge.SHELL, 0.24, 0.5, 0.8) if tall > 50.0 else f.metal(Forge.STEEL, 0.75, 0.5, 0.5)
		var lay := func(points: Array, low: float, high: float, bevel: float, material: Material, shadow := true) -> void:
			var poly := PackedVector2Array()
			for p: Array in points: poly.append(Vector2(p[0] * a, -p[1] * tall))
			f.add(f.prism(poly, low, high, bevel, true), material, Transform3D.IDENTITY, n, shadow)
		lay.call([[-1, 0], [1, 0], [1, 0.72], [0.62, 1], [-0.62, 1], [-1, 0.72]], -4.0, 0.0, 1.0, f.metal(Forge.DARK, 0.32 + matt, 0.6))
		for s: float in [-1.0, 1.0]:
			lay.call([[s, 0], [s * 0.80, 0], [s * 0.80, 0.66], [s * 0.50, 0.90], [s * 0.62, 1], [s, 0.72]], -5.5, 3.4, 1.2, trim)
			lay.call([[s * 0.92, 0.52], [s * 0.88, 0.52], [s * 0.88, 0.68], [s * 0.92, 0.68]], 3.0, 4.2, 0.1, f.slot(0), false)
		lay.call([[-0.50, 0.88], [0.50, 0.88], [0.60, 0.985], [-0.60, 0.985]], -5.5, 3.4, 1.2, trim)
		lay.call([[-0.72, 0.40], [0.72, 0.40], [0.72, 0.62], [0.46, 0.83], [-0.46, 0.83], [-0.72, 0.62]], 0.0, 1.6, 0.6, f.metal(Forge.STEEL, 0.25 + matt, 0.5))
		lay.call([[-0.60, 0.45], [0.60, 0.45], [0.60, 0.60], [0.40, 0.77], [-0.40, 0.77], [-0.60, 0.60]], 1.5, 2.2, 0.2, f.glow(tone, 0.35), false)
		for i in 5: lay.call([[-0.5 + i * 0.21, 0.47], [-0.37 + i * 0.21, 0.47], [-0.37 + i * 0.21, 0.58], [-0.5 + i * 0.21, 0.58]], 2.0, 2.8, 0.1, f.slot(0), false)
		lay.call([[-0.78, 0.13], [0.78, 0.13], [0.78, 0.30], [-0.78, 0.30]], 0.0, 1.4, 0.4, f.metal(Forge.RUBBER, 0.6, 0.2, 0.2))
		for i in 6:
			var q := -0.74 + i * 0.25
			lay.call([[q, 0.145], [q + 0.12, 0.145], [q + 0.24, 0.285], [q + 0.12, 0.285]], 1.2, 1.9, 0.1, f.metal(Color(0.85, 0.55, 0.05), 0.45, 0.6, 0.2))


	func pose(go: float) -> void:
		var leave := 1.05 if _down else 1.42
		f.set_power(Machine.ramp(go, 0.0, 0.2) * (1.0 - Machine.ramp(go, ENDS - 0.35, ENDS)))
		Machine.dial_frame(_frame, Machine.ramp(go, 0.0, 0.1) * (1.0 - Machine.ramp(go, leave, leave + 0.4)))
		var hum := 0.85 + 0.15 * sin(go * 16.0)
		_slots.set_shader_parameter("power", (0.6 + 1.6 * Machine.ramp(go, 0.35, 0.55)) * hum * (1.0 - 0.8 * Machine.ramp(go, leave - 0.2, leave)))
		for i in 3:
			var wait: float = [0.08, 0.0, 0.08][i]   # los de los lados, a la vez
			var up := Machine.land(go, 0.06 + wait, 0.42 + wait, 1.1)
			# Al hundirse, los lados primero; si resta, el del centro y de golpe.
			var from: float = leave + (0.14 * [1, 0, 1][i] if _down else 0.06 * [0, 1, 0][i])
			var sunk := clampf((go - from) / (0.16 if _down else 0.42), 0.0, 1.0)
			up *= 1.0 - (sunk * sunk if _down else smoothstep(0.0, 1.0, sunk))
			_pose_wall(_walls[i], up)
		var made := Machine.ramp(go, 0.42, 0.85)
		var burst := Machine.swell(go, 0.75, 0.88, 0.9, 1.25)
		Machine.tune(_dome, {"shown": made, "t": go, "broken": Machine.ramp(go, leave - 0.12, leave + 0.12) if _down else 0.0})
		Forge.dial(_dome, (2.6 * hum + 1.6 * burst) * float(go > 0.42) * (1.0 - Machine.ramp(go, leave + 0.02, leave + 0.35)))
		_lamp.light_energy = 0.25 * made * (1.0 - Machine.ramp(go, leave, leave + 0.3)) + 0.3 * burst
		Machine.tune(_dust, {"t": go - 0.05})
		Machine.tune(_debris, {"t": go - leave + 0.05 if _down else -1.0})


	func _pose_wall(wall: Dictionary, up: float) -> void:
		var node: Node3D = wall["node"]
		var tall: float = wall["tall"]
		node.visible = up > 0.004
		wall["slot"].position.y = -3.6 * S * (1.0 - clampf(up * 8.0, 0.0, 1.0))
		node.transform = Transform3D(wall["basis"], wall["foot"] - wall["up"] * (tall + 4.0) * (1.0 - up) * S)
		for rod: Array in wall["rods"]:
			var low: Vector3 = wall["foot"] + wall["side"] * rod[0] * 0.085 + wall["face"] * 0.17 + Vector3(0, 0.02, 0)
			var high: Vector3 = node.transform * (Vector3(rod[0] * 8.5, 2.0, -tall * 0.40) * S)
			var shown := high.y > 0.05
			for i in range(1, 5): rod[i].visible = shown
			if not shown: continue
			Machine.stretch(rod[1], low, low.lerp(high, 0.60))
			Machine.stretch(rod[2], low.lerp(high, 0.5), high)
			Machine.stretch(rod[3], low.lerp(high, 0.56), low.lerp(high, 0.62))

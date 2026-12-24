extends RefCounted
## Maquinas de Kaiba que tocan los LP (Pen de Kaiba, K15): el cañon de las magias de daño y el reactor
## de las que curan. Salen de la casilla de la carta activada, que hace de cartucho. El taller comun es
## duel_machine_kaiba.gd; quien las usa, duel_spell_families_kaiba.gd.
##
## `ready` 0-1 es la preparacion, que acaba justo cuando el motor avisa de los LP; `go`, los segundos
## desde ese aviso (-1 antes).

const Machine := preload("res://scenes/duel/duel_machine_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S
const AMBER := Machine.AMBER


# --- cañon -------------------------------------------------------------------------------------

class Cannon extends Machine:
	const TALL := 48.0
	const MUZZLE := 150.0
	const ENDS := 1.7
	const HOME := 1.60                 # la carta vuelve a su casilla
	const HOT := Color(1.0, 0.93, 0.80)

	var _well: Pit
	var _aim: Vector3
	var _way: Vector3
	var _yaw := 0.0
	var _tilt := 0.0
	var _post: Node3D
	var _gun: Node3D
	var _coils: ShaderMaterial
	var _rail: ShaderMaterial
	var _bars: Array = []
	var _hoses: Array = []
	var _card: MeshInstance3D
	var _roll := 0.0
	var _core: MeshInstance3D
	var _sheath: Array = []
	var _twist: Array = []
	var _rings: Array = []
	var _mouth: Array = []
	var _hit: Array = []
	var _beam_lamps: Array = []
	var _motes: MultiMeshInstance3D
	var _burst: Array = []
	var _steam: MultiMeshInstance3D
	var _soot: MultiMeshInstance3D
	var _sight: Node3D
	var _sight_paint: ShaderMaterial


	## `target`: centro de la capsula de LP, en pantalla.
	func _init(forge: Forge, place: Vector2, art: Texture2D, roll: float, ground: Texture2D, target: Vector2) -> void:
		super(forge, place, AMBER)
		_roll = roll
		_aim = f.above(target, 10.0)
		_well = pit(place, 30.0, ground)
		var pivot := spot(0, 0, TALL)
		_way = (_aim - pivot).normalized()
		_yaw = atan2(-_way.x, -_way.z)
		_tilt = asin(_way.y)
		_post = f.model(["gun post"], _build_post, Transform3D(Basis.IDENTITY, spot()))
		_coils = f.lamp_paint(tone, 1.0)
		_rail = f.lamp_paint(tone, 1.0)
		_gun = f.hub(pivot)
		f.model(["gun"], _build_gun, Transform3D.IDENTITY, _gun, [_coils, _rail])
		for i in 5: _bars.append(f.add(f.box(4.4, 0.8, 3.4, 0.2), f.lamp_paint(tone, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 15.2, 7 - i * 5.4) * S), _gun, false))
		for s: float in [-1.0, 1.0]: _hoses.append([s, f.add(Forge.hose(_hose_path(s), 2.1), f.metal(Forge.RUBBER, 0.45, 0.1, 0.1))])
		_card = f.card(art)
		var mouth := pivot + _way * MUZZLE * S
		_core = strut(3.6, f.lamp_paint(HOT, 0.0))
		for part: Array in [[8.5, Color(1.0, 0.50, 0.10), 1.2], [21.0, Color(1.0, 0.24, 0.03), 2.4]]:
			var sleeve := f.add(f.tube(part[0], part[0], 1.0, 24), f.paint(Forge.SOFT, {"tone": part[1], "sharp": part[2], "power": 0.0}), Transform3D.IDENTITY, null, false)
			_sheath.append(sleeve)
		for i in 2:
			var thread := coil(Vector4(12, 12, 0, (_aim - mouth).length() / S), (_aim - mouth).length() / S / 54.0, 0.7, Color(1.0, 0.72, 0.34), null, 1.0, 200)
			thread.transform = Transform3D(Forge.span(mouth, _aim).basis, mouth)
			_twist.append(thread)
		for i in 3: _rings.append(f.add(f.ring(16 + i * 9, 0.9 - i * 0.2), f.ray_paint(tone), Transform3D(Forge.span(mouth, _aim).basis, mouth), null, false))
		_mouth = [f.halo(mouth, 130, tone, 0.0), f.halo(mouth, 50, Color(1.0, 0.85, 0.6), 0.0), f.lamp(mouth, tone, 0.0, 2.0)]
		_hit = [f.halo(_aim, 230, tone, 0.0), f.halo(_aim, 90, Color(1.0, 0.85, 0.6), 0.0)]
		for i in 4: _beam_lamps.append(f.lamp(mouth.lerp(_aim, i / 3.0) + Vector3(0, 0.12, 0), tone, 0.0, 1.8))
		_motes = cubes(GATHER, 110, Machine.shades(tone, 0.5), {"power": 1.2}, mouth)
		var back := -_way
		_burst = [sparks(220, _aim, {"way": back + Vector3(0, 0.5, 0), "reach": 210.0, "spread": 0.7, "life": 0.7, "fall": 90.0, "wide": 0.8, "until": 0.32, "level": 0.0}),
			sparks(90, _aim, {"way": back + Vector3(0, 0.3, 0.3), "reach": 110.0, "spread": 1.0, "life": 0.95, "fall": 70.0, "wide": 0.6, "until": 0.45, "tone": Color(1.0, 0.75, 0.4)})]
		_steam = smoke(14, mouth, {"climb": 60.0, "drift": 12.0, "size": 26.0, "life": 0.7, "until": 0.35, "power": 0.24, "tone": Color(0.50, 0.52, 0.56)})
		_soot = smoke(12, _aim, {"climb": 26.0, "drift": 70.0, "size": 74.0, "life": 0.9, "until": 0.2, "power": 0.24, "tone": Color(0.5, 0.22, 0.09)})
		_sight_paint = f.ray_paint(Color(1.0, 0.12, 0.10))
		_sight = f.model(["sight"], _build_sight, Transform3D.IDENTITY, null, [_sight_paint])
		_sight.global_transform = Transform3D(f.camera.global_transform.basis * Basis(Vector3.RIGHT, PI / 2), f.root.global_transform * _aim)
		pose(0.0, -1.0)


	## La mesa vuelve a dibujar la carta.
	func release() -> void:
		_card.hide()


	func _build_post(n: Node3D) -> void:
		f.add(f.tube(26, 26, 6), f.metal(Forge.DARK, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, -24, 0) * S), n)
		f.add(f.ring(24, 0.8), f.glow(tone, 2.0), Transform3D(Basis.IDENTITY, Vector3(0, -20, 0) * S), n, false)
		for i in 10: stud(Vector3(cos(i * TAU / 10) * 21, -21, sin(i * TAU / 10) * 21) * S, 1.5, n)
		f.add(f.prism(Forge.ngon(17, 8, PI / 8), -30, TALL - 25, 3), f.metal(Forge.STEEL, 0.3), Transform3D.IDENTITY, n)
		f.add(f.ring(15, 1.6), f.metal(Forge.SHELL, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, TALL - 24, 0) * S), n)


	## El cañon apunta hacia -Z desde el eje de giro.
	func _build_gun(n: Node3D) -> void:
		var put := func(mesh: Mesh, material: Material, x: float, y: float, z: float, shadow := true) -> void: f.add(mesh, material, Transform3D(Basis.IDENTITY, Vector3(x, y, z) * S), n, shadow)
		for s: float in [-1.0, 1.0]:
			put.call(f.box(5.5, 30, 24, 1.8), f.metal(Forge.SHELL, 0.24, 0.4, 0.8), s * 17.5, -8.0, 4.0)
			put.call(f.box(1.6, 12, 12, 0.5), f.metal(Forge.DARK, 0.3), s * 20.2, -2.0, 4.0)
			put.call(f.box(0.6, 2, 9, 0.2), f.glow(tone, 2.4), s * 21.0, -2.0, 4.0, false)
			put.call(f.box(5.0, 8.5, 122, 1.4), f.metal(Forge.STEEL, 0.24, 0.5), s * 7.2, 0.0, -78.0)
			put.call(f.box(3.4, 3.0, 104, 0.8), f.metal(Forge.SHELL, 0.22, 0.4, 0.8), s * 7.4, 5.2, -72.0)
			put.call(f.box(0.7, 1.4, 96, 0.1), f.slot(0), s * 9.9, 1.2, -72.0, false)
			put.call(f.box(4.2, 11, 20, 1.6), f.metal(Forge.SHELL, 0.2, 0.3, 0.8), s * 8.0, 0.5, -142.0)
			for i in 6: put.call(f.box(1.8, 9, 2.2, 0.4), f.metal(Forge.RUBBER, 0.5, 0.2, 0.3), s * 13.2, 1.0, 17.0 - i * 5)
		put.call(f.box(25, 20, 46, 4), f.metal(Forge.STEEL, 0.28, 0.5), 0.0, 0.0, 3.0)
		put.call(f.box(17, 5, 54, 2.4), f.metal(Forge.SHELL, 0.22, 0.4, 0.8), 0.0, 11.5, 0.0)
		put.call(f.box(6, 1.2, 30, 0.4), f.metal(Forge.RUBBER, 0.5, 0.1, 0.2), 0.0, 14.4, -4.0)
		put.call(f.box(4.4, 2.0, 118, 0.2), f.slot(1), 0.0, -1.0, -76.0, false)
		var up := Basis(Vector3.RIGHT, PI / 2)
		for i in 5:
			var place := Vector3(0, 1, -32.0 - i * 21.0) * S
			f.add(f.frame(Forge.octagon(14.5, 11, 4.5), Forge.octagon(10.2, 7.2, 3), -3, 3, 0.9), f.metal(Forge.DARK, 0.28, 0.4), Transform3D(up, place), n)
			f.add(f.frame(Forge.octagon(14.8, 11.3, 4.6), Forge.octagon(13.8, 10.3, 4.3), -0.7, 0.7, 0.1), f.slot(0), Transform3D(up, place), n, false)
			put.call(f.box(21, 15, 1.4, 0.5), f.metal(Forge.STEEL, 0.3), 0.0, 0.0, 29.0 + i * 3.2)


	func _build_sight(n: Node3D) -> void:
		for part: Array in [[34.0, 1.0], [21.0, 0.6]]: f.add(f.ring(part[0], part[1]), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 24:
			var ray := Vector3(cos(i * TAU / 24), 0, sin(i * TAU / 24)) * S
			f.rod(ray * 36.7, ray * (40.8 if i % 3 else 43.5), 0.55, f.slot(0), n)
		for i in 4:
			var ray := Vector3(cos(i * TAU / 4), 0, sin(i * TAU / 4)) * S
			f.rod(ray * 27.2, ray * 46.0, 1.1, f.slot(0), n)


	## Manguera del culote al pozo, con el cañon ya apuntado.
	func _hose_path(s: float) -> Array:
		var gun := Transform3D(Basis.from_euler(Vector3(_tilt, _yaw, 0)), spot(0, 0, TALL))
		var a := gun * (Vector3(s * 9, -2, 44) * S)
		var b := gun * (Vector3(s * 16, -6, 74) * S)
		b.y = maxf(b.y, 0.10)
		var c := spot(s * 12.0, 20.0 * signf(at.y - 300.0), -10)
		var out := []
		for i in 15:
			var u := i / 14.0
			out.append(a * (1 - u) * (1 - u) + b * 2 * u * (1 - u) + c * u * u)
		return out


	func pose(ready: float, go: float) -> void:
		var late := maxf(go, 0.0)
		var fired := go >= 0.0
		var leaving := Machine.ramp(late, 0.82, 1.32)
		f.set_power(Machine.ramp(ready, 0.0, 0.2) * (1.0 - Machine.ramp(late, 1.3, ENDS - 0.05)))
		_well.pose(Machine.ramp(ready, 0.10, 0.34) * (1.0 - Machine.ramp(late, 1.25, 1.58)))
		var rise := Machine.ramp(ready, 0.20, 0.52) * (1.0 - leaving)
		var turned := Machine.land(ready, 0.46, 0.76, 1.0) * (1.0 - Machine.ramp(late, 0.70, 1.05))
		var heat := Machine.ramp(ready, 0.62, 1.0) if not fired else 1.0 - Machine.ramp(late, 0.34, 0.9)
		var kick := 15.0 * Machine.swell(late, 0.0, 0.04, 0.10, 0.60) if fired else 0.0
		_post.visible = _well.node.visible
		_post.position.y = lerpf(-90.0, 0.0, rise) * S
		# Sale de pie por el pozo y luego baja hacia su blanco.
		var up := PI * 0.5
		_gun.basis = Basis.from_euler(Vector3(lerpf(up, _tilt, turned), _yaw, 0))
		_gun.position = spot(0, 0, lerpf(-MUZZLE - 20.0, TALL, rise)) + _gun.basis.z * kick * S
		_gun.visible = _post.visible
		_coils.set_shader_parameter("power", 0.5 + 2.6 * heat)
		_rail.set_shader_parameter("power", 0.3 + 2.8 * heat)
		for i in 5: Forge.dial(_bars[i], 0.35 + 2.2 * clampf(heat * 5.0 - (4 - i), 0.0, 1.0))
		for hose: Array in _hoses:
			hose[1].visible = turned > 0.92
			hose[1].position = _gun.basis.z * kick * 0.6 * S
		_pose_card(ready, late, turned)
		var charge := Machine.ramp(ready, 0.66, 0.95) if not fired else 0.0
		Machine.tune(_motes, {"t": ready * 1.6, "on": charge})
		_motes.visible = charge > 0.01
		var flash := Machine.swell(late, 0.0, 0.03, 0.18, 0.62) if fired else 0.0
		Forge.dial(_mouth[0], 0.55 * charge * (0.85 + 0.15 * sin(ready * 90.0)) + 1.0 * flash)
		Forge.dial(_mouth[1], 1.0 * charge + 1.6 * flash)
		_mouth[2].light_energy = 0.45 * charge + 0.7 * flash
		_sight.visible = ready > 0.5 and late < 0.12
		_sight.global_transform.basis = f.camera.global_transform.basis * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 2.2 * (1.0 - Machine.ramp(ready, 0.5, 0.85))) * Basis.from_scale(Vector3.ONE * (2.4 - 1.4 * Machine.ramp(ready, 0.5, 0.85)))
		_sight_paint.set_shader_parameter("power", 2.2 * Machine.ramp(ready, 0.5, 0.65) * (1.0 - Machine.ramp(late, 0.0, 0.12)) * (1.0 if ready < 0.88 or sin(ready * 200.0) > -0.3 else 0.4))
		_pose_beam(fired, late)


	## La carta deja su casilla y se pone detras del cañon; al final vuelve.
	func _pose_card(ready: float, late: float, turned: float) -> void:
		var up := Machine.ramp(ready, 0.0, 0.16) * (1.0 - Machine.ramp(late, 1.06, 1.36))
		var flat := Vector3(_way.x, 0, _way.z).normalized()
		var behind := Machine.ramp(ready, 0.22, 0.55) * (1.0 - Machine.ramp(late, 0.82, 1.15))
		var kick := 0.10 * Machine.swell(late, 0.0, 0.05, 0.08, 0.4) if late > 0.0 else 0.0
		var here := spot(0, 0, 0.4 + 60.0 * up) - flat * (0.66 * behind + kick)
		here.y = lerpf(here.y, (TALL + 6.0) * S, behind)
		var pose := Basis(Vector3.RIGHT, 0.45 * up) * Basis(Vector3.UP, _roll * (1.0 - up))
		_card.transform = Transform3D(pose.scaled(Vector3.ONE * (1.0 - 0.12 * behind)), here)
		Machine.tune(_card, {"still": 1.0 - up, "dim": f.shade()})


	func _pose_beam(fired: bool, late: float) -> void:
		var force := Machine.swell(late, 0.0, 0.025, 0.42, 0.62) if fired else 0.0
		var mouth := spot(0, 0, TALL) + _way * (MUZZLE - 6.0) * S
		var head := mouth.lerp(_aim, Machine.ramp(late, 0.0, 0.05))
		var hum := 0.9 + 0.1 * sin(late * 160.0)
		_core.visible = force > 0.01
		if _core.visible:
			Machine.stretch(_core, mouth, head)
			for sleeve: MeshInstance3D in _sheath: Machine.stretch(sleeve, mouth, head)
			_core.scale = Vector3(force * hum, _core.scale.y, force * hum)
		Forge.dial(_core, 1.0 * float(_core.visible))
		Forge.dial(_sheath[0], 1.1 * force * hum)
		Forge.dial(_sheath[1], 0.42 * force * hum)
		for i in 2:
			Forge.dial(_twist[i], 1.7 * Machine.swell(late, 0.02, 0.07, 0.36, 0.60) * float(fired))
			_twist[i].rotation = Vector3.ZERO
			_twist[i].transform.basis = Forge.span(mouth, _aim).basis * Basis(Vector3.UP, i * PI - late * 26.0)
			Machine.tune(_twist[i], {"shape": Vector4(13.0 + 13.0 * late, 13.0 + 13.0 * late, 0, (_aim - mouth).length() / S)})
		for i in 3:
			var age := (late - 0.03 * i) / 0.40
			Forge.dial(_rings[i], 2.4 * (1.0 - age) if fired and age > 0.0 and age < 1.0 else 0.0)
			_rings[i].position = mouth + _way * (0.10 + i * 0.30 + 0.5 * age)
			_rings[i].scale = Vector3.ONE * (0.5 + 0.8 * ease(clampf(age, 0.0, 1.0), 0.4))
		for lamp: OmniLight3D in _beam_lamps: lamp.light_energy = 0.42 * force
		var struck := Machine.swell(late, 0.03, 0.07, 0.44, 0.80) if fired else 0.0
		Forge.dial(_hit[0], 0.8 * struck)
		Forge.dial(_hit[1], 1.8 * struck)
		for item: MultiMeshInstance3D in _burst:
			item.visible = fired
			Machine.tune(item, {"t": late - 0.05})
		_soot.visible = fired
		Machine.tune(_soot, {"t": late - 0.07})
		_steam.visible = fired
		Machine.tune(_steam, {"t": late - 0.52})


# --- reactor -----------------------------------------------------------------------------------

class Reactor extends Machine:
	const TALL := 52.0
	const ENDS := 1.75
	const HOME := 1.62
	const GREEN := Color(0.1, 1.0, 0.45)
	const GLASS := "shader_type spatial;\nrender_mode cull_back, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float fill = 1.0;
uniform float t = 0.0;
uniform float power = 1.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float y = at.y / 0.52 + 0.5;
	float turn = atan(at.z, at.x) + t * 3.0;
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5);
	vec2 round_ = vec2(cos(turn), sin(turn)) * 1.6;
	float s = noise(round_ * 1.5 + vec2(0.0, y * 7.0 - t * 4.0)) * 0.6 + noise(round_ * 4.0 + vec2(y * 9.0, y * 14.0 - t * 7.0)) * 0.4;
	float full = smoothstep(fill + 0.02, fill - 0.02, y);
	float line = exp(-abs(y - fill) * 60.0) * step(0.01, fill);
	ALBEDO = vec3(0.04, 0.10, 0.09);
	METALLIC = 0.0;
	ROUGHNESS = 0.05;
	SPECULAR = 0.9;
	EMISSION = (tone * (0.10 + 0.55 * smoothstep(0.42, 0.85, s)) * full + tone * line * 1.2 + vec3(0.6, 1.0, 0.9) * rim * 0.35) * power;
	ALPHA = clamp(0.10 + 0.30 * full * smoothstep(0.35, 0.8, s) + rim * 0.55 + line * 0.7, 0.0, 0.9);
}
"""
	const PLASMA := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float power = 1.0;
uniform float t = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) discard;
	float a = atan(p.y, p.x) + 5.0 * (1.0 - r) + t * 5.0;
	vec2 q = vec2(cos(a), sin(a)) * r;
	float s = noise(q * 4.0 + 3.0) * 0.6 + noise(q * 11.0 + t) * 0.4;
	ALBEDO = (tone * (0.08 + 1.3 * smoothstep(0.38, 0.75, s)) + vec3(0.7, 1.0, 0.8) * (smoothstep(0.66, 0.85, s) * 0.8 + exp(-r * r * 14.0) * 1.2)) * power;
}
"""
	## Goma del cable: solo se ve hasta donde ha salido, con un pulso de energia que lo recorre.
	const CABLE := """
shader_type spatial;
uniform vec3 tone : source_color;
uniform float shown = 1.0;
uniform float flow = 0.0;
uniform float t = 0.0;
void fragment() {
	if (UV.x > shown) discard;
	ALBEDO = vec3(0.035, 0.04, 0.05);
	ROUGHNESS = 0.4;
	SPECULAR = 0.5;
	float band = fract(UV.x * 15.0);
	float ring = smoothstep(0.0, 0.05, band) * smoothstep(0.34, 0.29, band);
	float wave = 0.35 + 0.9 * pow(0.5 + 0.5 * sin(UV.x * 34.0 - t * 26.0), 3.0);
	float collar = step(0.5, band) * step(band, 0.78);
	ALBEDO = mix(ALBEDO, vec3(0.44, 0.52, 0.62), collar);
	METALLIC = collar * 0.9;
	EMISSION = tone * ring * flow * wave;
}
"""

	var _well: Pit
	var _body: Node3D
	var _lights: ShaderMaterial
	var _glass: MeshInstance3D
	var _plasma: MeshInstance3D
	var _cable: MeshInstance3D
	var _path: Array = []
	var _plug: Node3D
	var _plug_light: ShaderMaterial
	var _card: MeshInstance3D
	var _roll := 0.0
	var _hoops: Array = []
	var _lamps: Array = []
	var _along: Array = []
	var _bolts: Array = []
	var _halo: MeshInstance3D
	var _sparks: MultiMeshInstance3D
	var _vapour: MultiMeshInstance3D
	var _cubes: MultiMeshInstance3D
	var _glow: OmniLight3D


	## `socket`: punta de la capsula de LP; `middle`: su centro. Los dos en pantalla.
	func _init(forge: Forge, place: Vector2, art: Texture2D, roll: float, ground: Texture2D, socket: Vector2, middle: Vector2) -> void:
		super(forge, place, GREEN)
		_roll = roll
		_well = pit(place, 26.0, ground)
		_body = f.hub(spot())
		_lights = f.lamp_paint(tone, 1.0)
		f.model(["reactor"], _build_body, Transform3D.IDENTITY, _body, [_lights])
		var pipe: Mesh = f._kept(["glass"], func() -> Mesh:
			var mesh := CylinderMesh.new()
			mesh.top_radius = 20 * S
			mesh.bottom_radius = 20 * S
			mesh.height = TALL * S
			mesh.radial_segments = 48
			mesh.cap_top = false
			mesh.cap_bottom = false
			return mesh)
		_glass = f.add(pipe, f.paint(GLASS, {"tone": tone}), Transform3D(Basis.IDENTITY, Vector3(0, 6 + TALL * 0.5, 0) * S), _body, false)
		var disc: Mesh = f._kept(["plasma"], func() -> Mesh:
			var mesh := PlaneMesh.new()
			mesh.size = Vector2.ONE * 39.5 * S
			return mesh)
		_plasma = f.add(disc, f.paint(PLASMA, {"tone": tone}), Transform3D.IDENTITY, _body, false)
		_path = _route(socket)
		_cable = f.add(Forge.hose(_path, 3.7, 12), f.paint(CABLE, {"tone": tone}))
		_plug_light = f.lamp_paint(tone, 0.8)
		_plug = f.model(["plug"], func(n: Node3D) -> void:
			f.rod(Vector3(0, 0, -0.10), Vector3(0, 0, 0.02), 6.4, f.metal(Forge.SHELL, 0.22, 0.3, 0.8), n)
			f.rod(Vector3.ZERO, Vector3(0, 0, 0.10), 5.0, f.metal(Forge.DARK, 0.3), n)
			f.rod(Vector3(0, 0, -0.05), Vector3(0, 0, -0.025), 6.8, f.slot(0), n), Transform3D.IDENTITY, null, [_plug_light])
		_card = f.card(art)
		for i in 3: _hoops.append(f.add(f.ring(15 - i * 3.0, 0.4), f.ray_paint(tone), Transform3D.IDENTITY, _body, false))
		for i in 3: _along.append(f.lamp(_path[int(lerpf(8, _path.size() - 1, i / 2.0))] + Vector3(0, 0.12, 0), tone, 0.0, 0.8))
		_lamps = [f.lamp(Vector3(0, 0.22 + TALL * S, 0), tone, 0.0, 0.8, _body), f.lamp(Vector3(0, TALL * 0.6 * S, 0.12), tone, 0.0, 0.6, _body)]
		for i in 4:
			var g := i * TAU / 4 + 0.5
			_bolts.append(bolt(spot(cos(g) * 21, sin(g) * 21, 24 + 14 * i), spot(cos(g) * 44, sin(g) * 50, 1), 6.0, 2.2, tone.lerp(Color.WHITE, 0.3)))
		_halo = f.halo(_path[-1], 90, tone, 0.0)
		_sparks = sparks(70, _path[-1], {"tone": Color(0.4, 1.0, 0.6), "reach": 60.0, "spread": 0.9, "life": 0.45, "until": 0.10, "wide": 0.4})
		_vapour = smoke(14, spot(0, 0, 2), {"ring": 36.0, "climb": 14.0, "drift": 16.0, "size": 34.0, "life": 0.7, "until": 0.2, "power": 0.18, "tone": Color(0.30, 0.55, 0.48)})
		var heart := f.above(middle, 6.0)
		_cubes = cubes(RISE, 120, Machine.shades(tone, 0.5), {"shape": Vector3(118, 22, 74), "power": 0.9}, heart)
		_glow = f.lamp(f.above(middle, 40.0), tone, 0.0, 2.2)
		pose(0.0, -1.0)


	## La mesa vuelve a dibujar la carta.
	func release() -> void:
		_card.hide()


	## Recorrido del cable hasta la capsula, por el borde de la mesa para no cruzar las cartas.
	func _route(socket: Vector2) -> Array:
		var own := at.y > 300.0
		var row := func(x: float, y: float, height: float) -> Vector3: return Forge.place(x, y if own else 600.0 - y, height)
		var end := f.above(socket, 6.0)
		var way := [row.call(at.x - 22.0, 476.0, 6.0), row.call(at.x - 46.0, 493.0, 17.0)]
		for stop: Array in [[366.0, 503.0, 13.0], [328.0, 512.0, 8.0], [292.0, 530.0, 6.0]]:
			if float(stop[0]) < at.x - 62.0: way.append(row.call(stop[0], stop[1], stop[2]))
		var last: Vector3 = way[-1]
		way.append(last.lerp(end, 0.5) + Vector3(0, 0, 0.10 if own else -0.10))
		way.append(end + Vector3(0.22, 0.02, -0.02 if own else 0.02))
		way.append(end)
		var out := []
		for i in way.size() - 1:
			for q in 9: out.append((way[i] as Vector3).cubic_interpolate(way[i + 1], way[maxi(i - 1, 0)], way[mini(i + 2, way.size() - 1)], q / 9.0))
		out.append(end)
		return out


	func _build_body(n: Node3D) -> void:
		var put := func(mesh: Mesh, material: Material, y: float, shadow := true) -> void: f.add(mesh, material, Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S), n, shadow)
		put.call(f.prism(Forge.ngon(28, 12), 0, 14, 3), f.metal(Forge.DARK, 0.35, 0.5), -14.0)
		put.call(f.prism(Forge.ngon(25, 12), 0, 6, 2), f.metal(Forge.STEEL, 0.25, 0.4), 0.0)
		put.call(f.ring(24.5, 0.8), f.slot(0), 1.0, false)
		for i in 12:
			var g := (i + 0.5) * TAU / 12
			stud(Vector3(cos(g) * 22, 5.8, sin(g) * 22) * S, 1.3, n)
			stud(Vector3(cos(g) * 22.6, 13.6 + TALL, sin(g) * 22.6) * S, 1.2, n)
		for i in 4:
			var g := i * TAU / 4 + PI / 4
			var a := Vector3(cos(g) * 23.5, 3, sin(g) * 23.5) * S
			var up := Vector3(0, TALL * S, 0)
			f.rod(a, a + up * 1.12, 1.7, f.metal(Forge.STEEL, 0.2, 0.3), n)
			f.rod(a + up * 0.25, a + up * 0.75, 2.5, f.metal(Forge.SHELL, 0.22, 0.3, 0.8), n)
			f.rod(a + up * 0.38, a + up * 0.62, 2.7, f.slot(0), n)
		for v: float in [0.33, 0.68]: put.call(f.ring(21, 1.5), f.metal(Forge.STEEL, 0.2, 0.3), 6 + TALL * v)
		put.call(f.frame(Forge.ngon(26, 12), Forge.ngon(19.5, 12), 0, 8, 2.0), f.metal(Forge.SHELL, 0.24, 0.4, 0.8), 6 + TALL)
		put.call(f.ring(19.6, 0.8), f.slot(0), 13 + TALL, false)
		for i in 3:
			var g := i * TAU / 3 + 0.5
			var side := Basis(Vector3.UP, PI / 2 - g)
			f.add(f.box(9, 7, 6, 1.6), f.metal(Forge.DARK, 0.3), Transform3D(side, Vector3(cos(g) * 26, 10 + TALL, sin(g) * 26) * S), n)
			f.add(f.box(5, 1.0, 2.4, 0.3), f.slot(0), Transform3D(side, Vector3(cos(g) * 26, 14 + TALL, sin(g) * 26) * S), n, false)


	func pose(ready: float, go: float) -> void:
		var late := maxf(go, 0.0)
		var fired := go >= 0.0
		f.charge = Machine.swell(late, 0.05, 0.45, 1.15, 1.55) if fired else 0.0
		f.set_power(Machine.ramp(ready, 0.0, 0.2) * (1.0 - Machine.ramp(late, 1.35, ENDS - 0.05)))
		_well.pose(Machine.ramp(ready, 0.10, 0.36) * (1.0 - Machine.ramp(late, 1.26, 1.60)))
		var rise := Machine.land(ready, 0.22, 0.56, 0.8) * (1.0 - Machine.ramp(late, 1.0, 1.37))
		_body.visible = _well.node.visible
		_body.position.y = lerpf(-92.0, 0.0, rise) * S
		var fill := lerpf(0.04, 1.0, Machine.ramp(ready, 0.50, 0.98)) if not fired else lerpf(1.0, 0.04, Machine.ramp(late, 0.02, 0.92))
		var clock := ready * 1.3 + late
		var flow := Machine.swell(late, 0.0, 0.08, 0.78, 0.96) if fired else 0.0
		var power := 0.45 + 0.35 * Machine.ramp(ready, 0.5, 1.0) + 0.5 * flow
		Machine.tune(_glass, {"fill": fill, "t": clock, "power": power})
		Machine.tune(_plasma, {"t": clock, "power": 0.5 + 0.6 * power})
		_plasma.position.y = (8.0 + TALL * maxf(fill, 0.45)) * S
		_lights.set_shader_parameter("power", 0.7 + 1.0 * power)
		_lamps[0].light_energy = 0.3 * power * rise
		_lamps[1].light_energy = 0.2 * power * rise
		var out := Machine.ramp(ready, 0.42, 0.94) * (1.0 - Machine.ramp(late, 0.88, 1.27))
		Machine.tune(_cable, {"shown": out, "flow": 1.5 * flow, "t": clock})
		_cable.visible = out > 0.01
		_plug.visible = _cable.visible
		var k := out * (_path.size() - 1)
		var i := mini(int(k), _path.size() - 2)
		var tip: Vector3 = (_path[i] as Vector3).lerp(_path[i + 1], k - i)
		var way: Vector3 = (_path[i + 1] - _path[i]).normalized()
		_plug.transform = Transform3D(Basis.looking_at(-way), tip)
		_plug_light.set_shader_parameter("power", 0.8 + 0.9 * flow + 0.8 * Machine.ramp(ready, 0.93, 1.0) * float(not fired))
		for n in 3: _along[n].light_energy = 0.16 * flow * (0.7 + 0.3 * sin(clock * 26.0 - n * 2.0))
		Forge.dial(_halo, 0.7 * flow * (0.85 + 0.15 * sin(clock * 40.0)))
		Machine.tune(_sparks, {"t": late if fired else -1.0})
		Machine.tune(_vapour, {"t": ready * 1.3 - 0.35})
		for n in 4:
			Machine.tune(_bolts[n], {"t": clock})
			Forge.dial(_bolts[n], 0.7 * flow * float(sin(clock * 21.0 + n * 1.9) > 0.0))
		var bright := Machine.swell(late, 0.10, 0.35, 1.10, 1.60) if fired else 0.0
		Machine.tune(_cubes, {"t": late, "on": bright})
		_cubes.visible = bright > 0.01
		_glow.light_energy = 0.28 * bright
		_pose_card(ready, late, rise, power)


	func _pose_card(ready: float, late: float, rise: float, power: float) -> void:
		var up := Machine.ramp(ready, 0.0, 0.18) * (1.0 - Machine.ramp(late, 1.20, 1.55))
		var high := maxf(46.0, (TALL + 52.0) * Machine.ramp(rise, 0.25, 1.0))
		var here := spot(0, -6.0 * up * signf(at.y - 300.0), 0.4 + (high + 2.0 * sin(ready * 4.0 + late * 5.0)) * up)
		var pose := Basis(Vector3.RIGHT, 0.62 * up) * Basis(Vector3.UP, _roll * (1.0 - up))
		_card.transform = Transform3D(pose.scaled(Vector3.ONE * (1.0 - 0.2 * up)), here)
		Machine.tune(_card, {"still": 1.0 - up, "dim": f.shade()})
		for i in 3:
			_hoops[i].position = Vector3(0, TALL + 20.0 + i * 8.0, -i * 1.5) * S
			Forge.dial(_hoops[i], 1.4 * power * Machine.ramp(rise, 0.8, 1.0) * up)

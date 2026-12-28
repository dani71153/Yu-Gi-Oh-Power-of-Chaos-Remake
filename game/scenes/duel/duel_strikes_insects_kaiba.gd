extends RefCounted
## Armas de los insectos de Kaiba: avispas (Pen K30), araña (K32) y escarabajo (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Panal: siete avispas de acero salen de sus celdas, rodean al rival y lo cosen a agujas de luz.
class Swarm extends Base.Blow:
	const HIT := 0.70
	const ENDS := 1.95
	const BREAKS := 0.16
	const MANY := 7
	const CELL := 13.4
	var _comb: Node3D
	var _wasps := []
	var _wings := []
	var _needles := []
	var _marks := []
	var _trails := []
	var _spark: MultiMeshInstance3D
	var _fume: MultiMeshInstance3D
	var _leds: ShaderMaterial
	var _halo: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.66, 1.0, 0.16)))
		_leds = f.lamp_paint(tone, 1.4)
		_comb = f.model(["k30 comb"], _build_comb, Transform3D.IDENTITY, null, [_leds])
		for i in MANY:
			var hub := f.model(["k30 wasp"], _build_wasp, Transform3D.IDENTITY, null, [_leds])
			_wasps.append(hub)
			var pair := []
			for s: float in [-1.0, 1.0]:
				for k in 2:
					var wing := PackedVector2Array([Vector2(0, -0.6), Vector2(s * 5, -3.2), Vector2(s * 13, -3.0), Vector2(s * 16, -0.4), Vector2(s * 12, 2.4), Vector2(s * 4, 1.8)])
					pair.append([f.add(f.prism(wing, -0.1, 0.1, 0.05, true), f.ray_paint(tone.lerp(Color.WHITE, 0.55)), Transform3D.IDENTITY, hub, false), s, k])
			_wings.append(pair)
			_needles.append([laser(1.5, tone), laser(0.6, Color.WHITE)])
			_marks.append(f.halo(Vector3.ZERO, 26, tone.lerp(Color.WHITE, 0.3), 0.0))
			var pts := []
			for k in 24: pts.append(_flight(i, k / 23.0 * 0.62 + 0.24))
			_trails.append(trail(pts, 1.2, tone, 0.5))
		_spark = sparks(260, _end + Vector3(0, 5, 0) * S, {"until": 0.42, "life": 0.4, "reach": 80.0, "spread": 1.2, "wide": 0.9, "tone": tone, "power": 1.6})
		_fume = smoke(40, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.36, 0.48, 0.22), "ring": 22.0, "until": 0.4, "life": 0.8, "climb": 46.0, "drift": 22.0, "size": 34.0, "power": 0.24})
		_halo = f.halo(_end + Vector3(0, 8, 0) * S, 130, tone, 0.0)


	static func _cell(i: int) -> Vector2:
		return Vector2.ZERO if i == 0 else Vector2.from_angle((i - 1) * PI / 3 + PI / 6) * CELL * 1.78


	func _build_comb(n: Node3D) -> void:
		var hull := f.metal(Color(0.52, 0.58, 0.62), 0.30, 0.5, 0.85)
		f.add(f.prism(Forge.ngon(43, 6, PI / 6), -3, 3, 2.0, true), dark(), Transform3D.IDENTITY, n)
		for i in MANY:
			var c := _cell(i)
			var move := Transform3D(Basis.IDENTITY, Vector3(c.x, 0, c.y) * S)
			f.add(f.frame(Forge.ngon(CELL, 6), Forge.ngon(CELL - 2.8, 6), 2, 12, 1.2), hull, move, n)
			f.add(f.prism(Forge.ngon(CELL - 2.8, 6), 2.6, 3.4), black(), move, n)
			f.add(f.frame(Forge.ngon(CELL - 1.0, 6), Forge.ngon(CELL - 2.0, 6), 11.4, 12.6, 0.1), f.slot(0), move, n, false)
			f.add(f.frame(Forge.ngon(5.0, 6), Forge.ngon(4.0, 6), 3.2, 4.2, 0.1), f.slot(0), move, n, false)
		for k in 6:
			var a := k * PI / 3
			stud(Vector3(cos(a) * 38, 3, sin(a) * 38) * S, 2.2, n)


	## Avispa: mira a +Z, con el aguijon hacia el rival por debajo.
	func _build_wasp(n: Node3D) -> void:
		var gold := f.metal(Color(0.62, 0.66, 0.70), 0.28, 0.35, 0.85)
		var coal := f.metal(Color(0.13, 0.15, 0.17), 0.32, 0.35, 0.8)
		f.add(ball(4.0, 20), coal, Transform3D(Basis.from_scale(Vector3(1.0, 0.9, 1.15)), Vector3.ZERO), n)
		f.add(ball(3.2, 20), steel(), Transform3D(Basis.from_scale(Vector3(1.15, 0.9, 0.9)), Vector3(0, -0.4, 6.4) * S), n)
		for s: float in [-1.0, 1.0]:
			f.add(ball(1.7, 14), f.slot(0), Transform3D(Basis.from_scale(Vector3(0.8, 1.2, 1.2)), Vector3(s * 2.8, 0.4, 7.4) * S), n, false)
			f.rod(Vector3(s * 1.4, 1.6, 8) * S, Vector3(s * 4.4, 3.4, 13.4) * S, 0.35, coal, n)
			for k in 3:
				var knee := Vector3(s * (6 + k), -2.6, 2.4 - k * 3.2)
				f.rod(Vector3(s * 2, -2, 1.6 - k * 1.8) * S, knee * S, 0.5, coal, n)
				f.rod(knee * S, (knee + Vector3(s * 1.2, -5, -1.5)) * S, 0.35, coal, n)
		for k in 6:   # abdomen de anillos, curvado hacia abajo
			var u := k / 5.0
			var r := 4.3 * sin((0.28 + 0.66 * u) * PI) + 0.5
			var where := Vector3(0, -0.2 - 5.0 * u * u, -5.2 - 12.0 * u)
			f.add(ball(r, 18), gold if k % 2 == 0 else coal, Transform3D(Basis.from_scale(Vector3(1, 1, 0.62)), where * S), n)
			if k % 2 == 1: f.add(f.ring(r + 0.1, 0.42, 18), f.slot(0), Transform3D(Basis(Vector3.RIGHT, PI / 2 + 0.7 * u), where * S), n, false)
		f.add(f.tube(1.0, 0.06, 7.5, 8), chrome(), Transform3D(Basis(Vector3.RIGHT, -PI / 2 - 0.75), Vector3(0, -7.2, -20.4) * S), n)
		f.add(ball(1.2, 10), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, -5.8, -18.4) * S), n, false)


	## Donde esta la avispa `i` a la hora t: de su celda al corro, y vuelta.
	func _flight(i: int, t: float) -> Vector3:
		var c := _cell(i)
		var home := spot(c.x, c.y, 9)
		var a := i * TAU / MANY + (t - HIT) * 2.6
		var ring := _end + Vector3(cos(a) * (46 if i % 2 == 0 else 34), (34 if i % 2 == 0 else 50) + 3.0 * sin(t * 11.0 + i), sin(a) * (50 if i % 2 == 0 else 36)) * S
		var go := smoothstep(0.24 + i * 0.022, 0.52 + i * 0.022, t) * (1.0 - smoothstep(1.16 + i * 0.02, 1.52 + i * 0.02, t))
		var p := home.lerp(ring, go)
		return p + Vector3(sin(i * 2.4) * 16, 34, 0) * S * sin(go * PI)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.66, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.26, 0.3) * (1.0 - smoothstep(1.60, 1.80, t)) * left
		_comb.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(up, 0.01) * 0.94), spot(0, 0, lerpf(-14, 3, up)))
		_comb.visible = up > 0.02
		_leds.set_shader_parameter("power", 0.6 + 1.1 * up)
		for i in MANY:
			var here := _flight(i, t)
			var next := _flight(i, t + 0.02)
			var fast := next - here
			var look := _end + Vector3(0, 2, 0) * S - here
			var hunt := swell(t, 0.52, 0.64, 1.12, 1.24)
			var way := (fast.normalized() if fast.length() > 0.002 else Vector3(_way.x, 0, _way.y)).lerp(look.normalized(), hunt)
			if way.length() < 0.05 or absf(way.normalized().y) > 0.97: way += Vector3(_way.x, 0, _way.y) * 0.4
			_wasps[i].transform = Transform3D(_aimed(here, here + way).scaled_local(Vector3.ONE * 1.5 * maxf(up, 0.01)), here)
			_wasps[i].visible = up > 0.02
			var flies := swell(t, 0.18, 0.26, 1.50, 1.60)
			for wing: Array in _wings[i]:
				var s: float = wing[1]
				var flap := sin(now * 95.0 + i + wing[2] * 1.6) * 0.55 * flies
				wing[0].transform = Transform3D(Basis(Vector3.UP, s * (0.35 if wing[2] == 0 else 0.95) + s * 1.0 * (1.0 - flies)) * Basis(Vector3.BACK, s * (0.35 + flap)), Vector3(s * 1.4, 3.2, 1.0 - wing[2] * 1.6) * S)
				Forge.dial(wing[0], 0.26 * up)
			# Rafagas: cada una dispara tres veces, por turnos.
			var beat := fposmod((t - HIT) * 7.0 + i * 0.43, 1.0)
			var fire := left * (1.0 if t >= HIT - 0.02 and t < 1.10 else 0.0) * smoothstep(0.42, 0.30, beat)
			var a := i * 2.4 + floorf((t - HIT) * 7.0 + i * 0.43) * 1.7
			var hit := _end + Vector3(cos(a) * 15, 1.5, sin(a) * 22) * S
			var from: Vector3 = _wasps[i].transform * (Vector3(0, -0.4, 10) * S)
			for k in 2:
				stretch(_needles[i][k], from, hit)
				Forge.dial(_needles[i][k], [1.0, 1.9][k] * fire)
			_marks[i].position = hit
			Forge.dial(_marks[i], 1.1 * fire)
			tune(_trails[i], {"head": clampf((t - 0.24) / 0.62, 0.0, 1.4), "power": 0.45 * swell(t, 0.24, 0.32, 0.66, 0.90) * left})
		tune(_spark, {"t": t - HIT})
		tune(_fume, {"t": t - HIT - 0.06})
		Forge.dial(_halo, 0.18 * swell(t, HIT, HIT + 0.05, 1.05, 1.2) * _alive())
		_shine.light_energy = 0.22 * swell(t, HIT, HIT + 0.05, 1.05, 1.2) * _alive()
		_white.light_energy = 1.2 * up


## Araña: dispara su tela sobre la carta del rival, salta encima, la muerde y la hace pedazos.
class Spider extends Base.Arm:
	const HIT := 0.76
	const ENDS := 1.85
	const BREAKS := 0.12
	const WEB := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float shown = 0.0;
uniform float power = 1.0;
uniform float t = 0.0;
uniform vec3 tone : source_color;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * 72.0;
	float r = length(q);
	float a = atan(q.y, q.x) / 6.28318 + 0.5;
	float cell = a * 12.0;
	float id = floor(cell);
	float f_ = fract(cell);
	float far = mix(56.0 + 14.0 * h(id), 56.0 + 14.0 * h(mod(id + 1.0, 12.0)), f_);
	float spoke = min(f_, 1.0 - f_) / 12.0 * 6.28318 * r;
	float end_ = f_ < 0.5 ? 56.0 + 16.0 * h(id) : 56.0 + 16.0 * h(mod(id + 1.0, 12.0));
	float line = smoothstep(0.95, 0.25, spoke) * step(r, end_);
	float sag = r + 3.4 * sin(f_ * 3.14159) * r / 40.0;
	float turn = sag / 6.2 + 0.0;
	float coil = min(fract(turn), 1.0 - fract(turn)) * 6.2;
	line = max(line, smoothstep(0.75, 0.15, coil) * step(sag, 50.0) * 0.85);
	float dew = smoothstep(1.5, 0.6, length(vec2(spoke, coil))) * step(0.45, h(id + floor(turn + 0.5) * 7.0)) * step(sag, 50.0);
	float on = smoothstep(0.0, 5.0, shown * 78.0 - r);
	float tip = smoothstep(9.0, 0.0, abs(shown * 78.0 - r)) * (1.0 - step(0.999, shown));
	float k = clamp(line + dew, 0.0, 1.0) * on * power;
	ALBEDO = vec3(0.80, 0.86, 0.95) * k * 0.95 + tone * dew * on * power * 0.9 + vec3(1.0) * line * tip * power;
	ALPHA = k * 0.75;
}
"""
	var _body: Node3D
	var _legs := []                    # {bones, joints, hip, foot}
	var _fangs := []
	var _web: MeshInstance3D
	var _threads := []
	var _leds: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _venom: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.16, 0.12)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.10), 1.5)
		_body = f.model(["k32 spider"], _build_body, Transform3D.IDENTITY, null, [_leds])
		for s: float in [-1.0, 1.0]: _fangs.append(f.model(["k32 fang", s], _build_fang.bind(s), Transform3D.IDENTITY, _body, [_leds]))
		var iron := f.metal(Color(0.17, 0.18, 0.22), 0.28, 0.5, 0.9)
		for i in 8:
			var s := -1.0 if i % 2 == 0 else 1.0
			var row := i / 2
			var a: float = [0.42, 1.10, 1.95, 2.62][row]
			var far: float = [66.0, 56.0, 56.0, 72.0][row]
			var bones := []
			for q: Array in [[3.0, 2.4], [2.5, 1.7], [1.8, 0.35]]: bones.append(f.add(f.tube(q[0], q[1], 1.0, 12), iron if bones.size() != 1 else steel(), Transform3D.IDENTITY))
			var joints := []
			for r: float in [3.5, 2.9]: joints.append(f.add(ball(r, 14), chrome() if r > 3.0 else _leds, Transform3D.IDENTITY))
			_legs.append({"bones": bones, "joints": joints, "hip": Vector3(s * 9.0, 2, 14.0 - row * 7.0), "foot": Vector3(s * sin(a) * far, 0, cos(a) * far), "phase": row * 0.8 + (0.0 if s < 0 else 0.4)})
		_web = _floor(Vector2(150, 150), WEB, {"tone": tone}, 2.4)
		for i in 5: _threads.append(laser(0.55, Color(0.86, 0.92, 1.0)))
		_spark = sparks(180, _end + Vector3(0, 8, 0) * S, {"until": 0.12, "life": 0.55, "reach": 110.0, "spread": 1.2, "tone": tone, "power": 1.9})
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_venom = cubes(RISE, 60, shades(tone), {"shape": Vector3(26, 37, 60), "on": 0.0}, Forge.place(goal.x, goal.y, 2))
		_dust = smoke(40, _end + Vector3(0, 3, 0) * S, {"tone": Color(0.40, 0.42, 0.48), "ring": 40.0, "until": 0.10, "life": 0.7, "climb": 14.0, "drift": 44.0, "size": 34.0, "power": 0.28})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.6, 6.0], [1.9, -7.0], [2.7, 3.0]])


	## La cabeza mira a +Z.
	func _build_body(n: Node3D) -> void:
		var shell_ := f.metal(Color(0.13, 0.14, 0.18), 0.22, 0.4, 0.95)
		f.add(ball(1.0, 40), shell_, Transform3D(Basis.from_scale(Vector3(21, 17, 27)), Vector3(0, 6, -34) * S), n)
		f.add(ball(1.0, 36), shell_, Transform3D(Basis.from_scale(Vector3(13.5, 9, 17)), Vector3(0, 2, 4) * S), n)
		# Placas y reloj de arena encendido sobre el abdomen.
		for k in 4:
			var z := -20.0 - k * 9.0
			var w := sqrt(maxf(1.0 - pow((z + 34.0) / 27.0, 2.0), 0.0))
			f.add(f.ring(1.0, 0.055, 40), steel(), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(21.6 * w, 17.6 * w, 24)), Vector3(0, 6, z) * S), n)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(PackedVector2Array([Vector2(0, 0), Vector2(8.5, s * 14), Vector2(-8.5, s * 14)]), 0, 1.6, 0.4, true), f.slot(0), Transform3D(Basis(Vector3.RIGHT, s * 0.22), Vector3(0, 22.2, -34) * S), n, false)
			for k in 3: f.add(ball([2.7, 2.0, 1.5][k], 12), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(s * (3.4 + k * 2.9), 8.2 - k * 1.3, 15.5 - k * 2.2) * S), n, false)
		f.add(f.prism(PackedVector2Array([Vector2(-4, -8), Vector2(4, -8), Vector2(6, 4), Vector2(0, 10), Vector2(-6, 4)]), 9.5, 12, 1.0, true), steel(), Transform3D.IDENTITY, n)


	func _build_fang(n: Node3D, s: float) -> void:
		f.add(ball(4.6, 16), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)), n)
		f.add(f.tube(3.4, 0.2, 21, 12), chrome(), Transform3D(Basis(Vector3.RIGHT, 1.9) * Basis(Vector3.BACK, s * 0.10), Vector3(-s * 1.0, -2.4, 10) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.30, 0.4) * (1.0 - smoothstep(1.32, 1.60, t)) * left
		var leap := clampf((t - 0.52) / (HIT - 0.52), 0.0, 1.0)
		var home := smoothstep(1.16, 1.46, t)
		var u := leap * (1.0 - home)
		var air := sin(leap * PI) + 0.8 * sin(home * PI)
		var crouch := swell(t, 0.40, 0.51, 0.52, 0.58)
		var bite := swell(t, HIT + 0.02, HIT + 0.07, HIT + 0.09, HIT + 0.2) + 0.7 * swell(t, HIT + 0.2, HIT + 0.25, HIT + 0.27, HIT + 0.36)
		var here := _path(u * (1.0 if not held else 0.72), lerpf(4, 24, up) - 10 * crouch + 66 * air - 8 * bite)
		var turn := _ahead() * Basis(Vector3.RIGHT, -0.40 * cos(leap * PI) * sin(leap * PI) * 2.0 + 0.22 * bite)
		_body.transform = Transform3D(turn.scaled_local(Vector3.ONE * maxf(up, 0.01)), here)
		_body.visible = up > 0.02
		for i in 2: _fangs[i].transform = Transform3D(Basis(Vector3.UP, [1.0, -1.0][i] * (0.45 - 0.55 * bite)) * Basis(Vector3.RIGHT, 0.75 * bite), Vector3([-1.0, 1.0][i] * 5.5, 0, 18) * S)
		for one: Dictionary in _legs:
			var hip: Vector3 = _body.transform * ((one["hip"] as Vector3) * S)
			var foot: Vector3 = one["foot"]
			var walk := 0.0 if t > 0.40 else maxf(sin(now * 26.0 + one["phase"] * 4.0), 0.0) * (1.0 - smoothstep(0.30, 0.40, t))
			var flat := here + _ahead() * foot * S * lerpf(0.5, 1.0, up) * (1.0 - 0.28 * minf(air, 1.0))
			flat.y = (1.0 + 10.0 * walk) * S + minf(air, 1.0) * (here.y - 26 * S) * 0.9
			var out := (flat - hip)
			out.y = 0.0
			var knee := hip.lerp(flat, 0.36) + Vector3(0, (30.0 - 6.0 * crouch) * up, 0) * S
			var ankle := hip.lerp(flat, 0.80) + Vector3(0, 13.0 * up, 0) * S + out.normalized() * 5.0 * S
			stretch(one["bones"][0], hip, knee)
			stretch(one["bones"][1], knee, ankle)
			stretch(one["bones"][2], ankle, flat)
			one["joints"][0].position = knee
			one["joints"][1].position = ankle
			for item: Node3D in one["bones"] + one["joints"]: item.visible = up > 0.06
		var cast := smoothstep(0.32, 0.48, t)
		var net := smoothstep(0.40, 0.62, t)
		tune(_web, {"shown": net, "t": now, "power": swell(t, 0.36, 0.40, 1.06, 1.34) * _alive()})
		_web.visible = _end.y <= 0.0 and net > 0.0 and t < 1.4
		var mouth: Vector3 = _body.transform * (Vector3(0, 0, 24) * S)
		for i in 5:
			var a := i * TAU / 5 + 0.4
			var tip := mouth.lerp(_end + Vector3(cos(a) * 38 * net, 3, sin(a) * 38 * net) * S, cast)
			stretch(_threads[i], mouth, tip)
			Forge.dial(_threads[i], 0.95 * swell(t, 0.32, 0.36, 0.58, 0.72) * left)
		tune(_spark, {"t": t - HIT - 0.04 if struck else -1.0})
		tune(_dust, {"t": t - HIT})
		tune(_venom, {"t": now, "on": swell(t, HIT, HIT + 0.08, 1.0, 1.2) * _alive()})
		_ripple(_wave, (t - HIT) / 0.36, 0.6, 2.2, 1.2)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 40.0, 22.0)
		_shine.light_energy = 0.24 * swell(t, HIT, HIT + 0.05, 1.0, 1.3) * _alive()
		_white.light_energy = 1.3 * up


## Escarabajo: abre los elitros, vuela hasta el rival y le parte la carta con las pinzas.
class Beetle extends Base.Tool:
	const HIT := 0.82
	const ENDS := 2.0
	const BREAKS := 0.02
	const LANDS := 0.68
	## Ala de insecto batiendo: membrana con nervios que se ve borrosa.
	const FILM := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float power = 0.0;
void fragment() {
	float a = UV.x; float r = UV.y;
	float web = smoothstep(0.10, 0.0, abs(fract(a * 7.0 + 0.4 * sin(r * 6.0)) - 0.5) - 0.42 + 0.40);
	float vein = smoothstep(0.07, 0.0, min(fract(a * 6.0), 1.0 - fract(a * 6.0))) + 0.6 * smoothstep(0.06, 0.0, abs(fract(r * 5.0 + a * 2.0) - 0.5) - 0.0);
	float rim = smoothstep(0.93, 0.98, r) * smoothstep(1.0, 0.99, r);
	ALBEDO = (tone * (0.10 + 0.30 * vein) + mix(tone, vec3(1.0), 0.6) * rim * 0.9) * power;
	ALPHA = 0.10 * power;
}
"""
	var _body: Node3D
	var _shells := []
	var _films := []
	var _jaws := []
	var _legs := []
	var _leds: ShaderMaterial
	var _bite: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _pinch: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _dust: MultiMeshInstance3D
	var _wind: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.30, 1.0, 0.52)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.10), 1.2)
		_bite = f.lamp_paint(tone.lerp(Color.WHITE, 0.4), 0.8)
		_body = f.model(["k33 beetle"], _build_body, Transform3D.IDENTITY, null, [_leds])
		for s: float in [-1.0, 1.0]:
			for k in 2:
				var film := f.add(_film_mesh(s, [58.0, 44.0][k]), f.paint(FILM, {"tone": tone.lerp(Color.WHITE, 0.3)}), Transform3D.IDENTITY, _body, false)
				_films.append([film, s, k])
			_shells.append([f.model(["k33 elytron", s], _build_shell.bind(s), Transform3D.IDENTITY, _body, [_leds]), s])
			_jaws.append([f.model(["k33 pincer", s], _build_jaw.bind(s), Transform3D.IDENTITY, _body, [_leds, _bite]), s])
			for k in 3: _legs.append([f.model(["k33 beetle leg", s, k], _build_leg.bind(s, k), Transform3D.IDENTITY, _body, []), s, k])
		_spark = sparks(110, _end + Vector3(0, 8, 0) * S, {"until": 0.12, "life": 0.5, "reach": 150.0, "spread": 1.2, "tone": tone, "power": 0.9})
		_pinch = sparks(46, Vector3.ZERO, {"loops": true, "until": 0.10, "life": 0.25, "reach": 60.0, "spread": 1.2, "tone": tone.lerp(Color.WHITE, 0.4), "power": 0.0})
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 10, 0) * S, 150, tone, 0.0)
		_dust = smoke(44, _end + Vector3(0, 3, 0) * S, {"tone": Color(0.44, 0.47, 0.46), "ring": 38.0, "until": 0.12, "life": 0.7, "climb": 10.0, "drift": 58.0, "size": 34.0, "power": 0.26})
		_wind = smoke(40, spot(0, 0, 3), {"tone": Color(0.50, 0.56, 0.54), "ring": 30.0, "until": 0.25, "life": 0.6, "climb": 6.0, "drift": 60.0, "size": 32.0, "power": 0.24})


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(_way.y, _way.x)
		_slice(art, roll, [[a, 2.0], [a + 1.35, 5.0]])


	func _coat() -> ShaderMaterial: return f.metal(Color(0.10, 0.36, 0.24), 0.20, 0.25, 0.95)
	func _under() -> ShaderMaterial: return f.metal(Color(0.12, 0.13, 0.16), 0.32, 0.5, 0.85)


	## Cabeza hacia +Z.
	func _build_body(n: Node3D) -> void:
		f.add(loft([[-46, 1, 1, 1], [-42, 10, 5, 4], [-28, 18, 8, 6], [-10, 20, 9, 7], [2, 17, 8, 6]]), _under(), Transform3D.IDENTITY, n)
		for k in 5: f.add(loft([[-1.6, 17.5 - absf(k - 2.4) * 2.4, 8.6 - absf(k - 2.0) * 0.9, 2], [1.6, 18.2 - absf(k - 2.4) * 2.4, 9.0 - absf(k - 2.0) * 0.9, 2]]), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 0, -36 + k * 8) * S), n)
		# Torax y cabeza, chapas brillantes.
		f.add(loft([[-6, 15, 8, 6], [0, 21, 12, 7], [10, 20, 11, 7], [17, 14, 8, 6]], 26, 0.8), _coat(), Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-2, -3], [2, -3], [3.4, 6], [0, 13], [-3.4, 6]]), 10.6, 13.2, 1.0, true), f.slot(0), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3.ZERO), n, false)
		f.add(loft([[14, 12, 7, 5], [20, 14.5, 7.6, 5], [28, 13, 6, 4], [32, 8, 4, 3]], 26, 0.7), _coat(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			f.add(ball(3.0, 16), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(s * 13.4, 3.4, 22) * S), n, false)
			f.add(f.ring(3.4, 0.8, 18), chrome(), Transform3D(Basis(Vector3.BACK, -s * 1.1), Vector3(s * 13.0, 3.4, 22) * S), n)
			f.rod(Vector3(s * 9, 3, 30) * S, Vector3(s * 21, 7, 38) * S, 0.8, _under(), n)
			f.rod(Vector3(s * 21, 7, 38) * S, Vector3(s * 30, 5, 33) * S, 0.7, _under(), n)
			for k in 3: f.add(ball(1.7 - k * 0.2, 10), _under(), Transform3D(Basis.IDENTITY, Vector3(s * (30 + k * 1.4), 5, 33 - k * 2.6) * S), n)


	## Elitro: media cascara que cubre el abdomen; bisagra en el origen, junto al torax.
	func _build_shell(n: Node3D, s: float) -> void:
		var rows := []
		for k in 9:
			var u := k / 8.0
			rows.append([lerpf(2, -48, u), 10.6 * sqrt(maxf(1.0 - pow(u * 0.98, 3.2), 0.0)) + 0.3, 7.6 * sqrt(maxf(1.0 - pow(u * 0.96, 3.0), 0.0)) + 0.6, 0.8])
		rows.reverse()
		f.add(loft(rows, 26), _coat(), Transform3D(Basis.IDENTITY, Vector3(s * 10.2, 5.0, 0) * S), n)
		for q: Array in [[4.0, 0.9], [10.6, 1.0], [16.4, 0.75]]:   # nervios de luz
			var pts := []
			for k in 13:
				var u: float = k / 12.0 * q[1] * 0.88 + 0.04
				var wide := 10.6 * sqrt(maxf(1.0 - pow(u * 0.98, 3.2), 0.0))
				var tall := 7.6 * sqrt(maxf(1.0 - pow(u * 0.96, 3.0), 0.0))
				var x := clampf((q[0] - 10.2) / 10.6, -0.95, 0.95)
				pts.append(Vector3(s * (10.2 + x * wide), 5.0 + tall * sqrt(1.0 - x * x) + 0.25, lerpf(2, -48, u)) * S)
			f.add(Forge.hose(pts, 0.62 if q[0] < 12.0 else 0.45, 8), f.slot(0), Transform3D.IDENTITY, n, false)


	## Pinza dentada de ciervo volante; bisagra en el origen, la punta hacia +Z.
	func _build_jaw(n: Node3D, s: float) -> void:
		var horn := f.metal(Color(0.20, 0.21, 0.25), 0.22, 0.4, 0.95)
		f.add(f.prism(moon(Vector2(s * 5, -3), Vector2(s * 36, 24), Vector2(s * 3, 60), Vector2(s * 21, 30), Vector2(s * -4, 3)), -3.4, 3.4, 2.0, true), horn, Transform3D.IDENTITY, n)
		f.add(f.prism(moon(Vector2(s * 9, 3), Vector2(s * 33, 25), Vector2(s * 6, 54), Vector2(s * 29.4, 26), Vector2(s * 8, 4.4)), 3.0, 4.4, 0.1, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for q: Array in [[14.0, 20, 9.0], [17.0, 31, 12.0], [13.0, 42, 9.0]]:   # dientes hacia dentro
			f.add(f.tube(3.2, 0.2, q[2], 8), chrome(), Transform3D(Forge.span(Vector3.ZERO, Vector3(-s, 0, 0.10)).basis, Vector3(s * (q[0] - 1.0), 0, q[1]) * S), n)
		f.add(f.tube(3.0, 0.2, 13, 10), f.slot(1), Transform3D(Forge.span(Vector3.ZERO, Vector3(-s * 0.55, 0, 1)).basis, Vector3(s * 4, 0, 60) * S), n)
		f.add(ball(5.6, 18), steel(), Transform3D.IDENTITY, n)


	func _build_leg(n: Node3D, s: float, k: int) -> void:
		var a := [0.75, 1.65, 2.45][k] as float
		var out := Vector3(s * sin(a), 0, cos(a))
		var knee := out * 20 + Vector3(0, 9, 0)
		var foot := out * 38 + Vector3(0, -9, 0)
		f.rod(Vector3.ZERO, knee * S, 2.3, _under(), n)
		f.rod(knee * S, foot * S, 1.7, steel(), n)
		f.add(ball(2.7, 12), chrome(), Transform3D(Basis.IDENTITY, knee * S), n)
		f.add(f.tube(1.5, 0.1, 9, 8), chrome(), Transform3D(Forge.span(Vector3.ZERO, out + Vector3(0, -0.5, 0)).basis, (foot + out * 4) * S), n)
		for j in 3: f.add(f.tube(0.8, 0.1, 4, 6), chrome(), Transform3D(Forge.span(Vector3.ZERO, out.cross(Vector3.UP) * s).basis, (knee.lerp(foot, 0.3 + j * 0.22)) * S), n)


	func _film_mesh(s: float, long: float) -> Mesh:
		return f._kept(["k33 film", s, long], func() -> Mesh:
			var tool := Forge._start()
			for i in 17:
				var a := lerpf(0.10, 1.15, i / 16.0)
				var r := long * (0.80 + 0.20 * sin(i / 16.0 * PI))
				for k in 2:
					tool.set_uv(Vector2(i / 16.0, k))
					tool.set_normal(Vector3.UP)
					tool.add_vertex(Vector3(s * sin(a) * r * k, 0, -cos(a) * r * k) * S)
			for i in 16:
				for j: int in [0, 1, 3, 0, 3, 2]: tool.add_index(i * 2 + j)
			return tool.commit())


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.65, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.26, 0.4) * (1.0 - smoothstep(1.50, 1.74, t)) * left
		var fly := smoothstep(0.40, LANDS, t)
		var home := smoothstep(1.12, 1.50, t)
		var u := fly * (1.0 - home)
		var air := sin(fly * PI) + sin(home * PI)
		var open := clampf(smoothstep(0.24, 0.38, t) - smoothstep(LANDS, LANDS + 0.10, t) + smoothstep(1.02, 1.12, t) - smoothstep(1.46, 1.56, t), 0.0, 1.0)
		var bite := smoothstep(HIT - 0.075, HIT + 0.01, t) * (1.0 - smoothstep(1.0, 1.12, t))
		var gape := swell(t, 0.52, LANDS, HIT - 0.08, HIT)
		# Se posa corto: lo que alcanza son las pinzas.
		var stop := (_far - 58.0) / _far
		var here := _path(u * stop, lerpf(-4, 13, up) + 46.0 * minf(air, 1.0) + (1.6 * sin(now * 40.0) if open > 0.5 else 0.0) - 4.0 * bite)
		if held: here.y += _end.y * u
		var tilt := -0.18 * sin(fly * TAU) * (1.0 - home) + 0.10 * bite
		_body.transform = Transform3D((_ahead() * Basis(Vector3.RIGHT, tilt)).scaled_local(Vector3.ONE * maxf(up, 0.01)), here)
		_body.visible = up > 0.02
		for one: Array in _shells:
			var s: float = one[1]
			one[0].transform = Transform3D(Basis(Vector3.UP, -s * 1.02 * open) * Basis(Vector3.BACK, s * 0.62 * open), Vector3(s * 3.0 * open, 3.0 + 3.0 * open, 0) * S)
		for one: Array in _films:
			var s: float = one[1]
			var beat := sin(now * 95.0 + one[2] * 1.4)
			one[0].transform = Transform3D(Basis(Vector3.UP, -s * (0.55 + 0.45 * one[2]) * open) * Basis(Vector3.BACK, s * (0.12 + 0.42 * beat)), Vector3(s * 5, 11, -3) * S)
			one[0].scale = Vector3.ONE * maxf(open, 0.01)
			tune(one[0], {"power": 1.5 * open})
		for one: Array in _jaws:
			var s: float = one[1]
			one[0].transform = Transform3D(Basis(Vector3.UP, s * (0.10 + 0.52 * gape - 0.26 * bite + 0.03 * sin(now * 60.0) * bite)), Vector3(s * 9, 0, 28) * S)
		for one: Array in _legs:
			var s: float = one[1]
			one[0].transform = Transform3D(Basis(Vector3.UP, s * 0.12 * sin(now * 14.0 + one[2] * 2.0) * (1.0 - bite)) * Basis(Vector3.BACK, s * -0.35 * minf(air, 1.0)), Vector3(s * 13, 0, 9 - one[2] * 9) * S)
		tune(_spark, {"t": t - HIT})
		_pinch.position = _end + Vector3(0, 6, 0) * S
		tune(_pinch, {"t": now, "power": 0.8 * swell(t, HIT - 0.02, HIT, 0.98, 1.06) * _alive()})
		tune(_dust, {"t": t - LANDS if left > 0.5 else -1.0})
		tune(_wind, {"t": t - 0.36 if left > 0.5 else -1.0})
		_ripple(_wave, (t - HIT) / 0.34, 0.6, 2.2, 1.4)
		Forge.dial(_halo, 0.22 * swell(t, HIT - 0.02, HIT + 0.02, HIT + 0.06, HIT + 0.3) * _alive())
		_bite.set_shader_parameter("power", 0.8 + 1.6 * maxf(gape, bite))
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 50.0, 40.0)
		_shine.light_energy = 0.18 * swell(t, HIT, HIT + 0.03, 1.0, 1.35) * _alive()
		_white.light_energy = 1.3 * up

extends RefCounted
## Cuerpos que salen en persona cuando la carta de Kaiba esta potenciada (Pen K33, puntos 14 y 15, y K34): la
## figura torneada con su circulo y lo que comparten los catorce campeones. `dress`: boost, cuanto ha subido el
## ataque (0.4 es +500 y 1 es +1000 o mas); aim, si se giran hacia la carta que atacan (1) o se quedan mirando al
## jugador (0). Se montan sin la media vuelta del rival: siempre salen derechos.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Lo que comparten: la esfera negra, su remolino, el baculo y los cuernos torneados.
class Figure extends Base.Tool:
	const ORB := "shader_type spatial;\nrender_mode unshaded, shadows_disabled, cull_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float heat = 1.0;
uniform float gone = 0.0;
varying vec3 d;
void vertex() { d = normalize(VERTEX); }
void fragment() {
	float g = t * 2.6 + d.y * 2.2;
	vec3 p = vec3(cos(g) * d.x - sin(g) * d.z, d.y, sin(g) * d.x + cos(g) * d.z);
	float n = noise(p.xy * 2.6 + p.z * 1.7 + 11.0) * 0.65 + noise(p.zy * 5.2 + p.x * 3.1 + 5.0) * 0.35;
	if (n * 0.9 + 0.06 < gone) discard;
	float rim = 1.0 - clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float vein = smoothstep(0.050, 0.0, abs(n - 0.5)) + 0.5 * smoothstep(0.03, 0.0, abs(n - 0.36));
	vec3 c = vec3(0.010, 0.003, 0.022) + tone * vein * 0.85 * heat * (0.4 + 0.6 * noise(p.xz * 2.0 + t));
	c += mix(tone, vec3(1.0), 0.18) * pow(rim, 2.6) * 2.4 * heat;
	c += tone * 2.2 * smoothstep(0.10, 0.0, n * 0.9 + 0.06 - gone) * step(0.001, gone);
	ALBEDO = c;
}
"""
	## Remolino: oscurece la mesa y arrastra la luz en espiral.
	const SWIRL := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float power = 0.0;
uniform float hole = 0.22;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float w = atan(q.y, q.x) + 3.4 * log(max(r, 0.04)) + t * 5.0;
	vec2 p = vec2(cos(w), sin(w)) * 1.7;
	float n = noise(p + 7.0) * 0.6 + noise(p * 2.6 + r * 3.0 + 3.0) * 0.4;
	float band = smoothstep(1.0, 0.45, r) * smoothstep(hole * 0.8, hole * 1.5, r);
	float arm = pow(smoothstep(0.42, 0.78, n), 1.4);
	float lip = smoothstep(0.05, 0.0, abs(r - hole * 1.35));
	ALBEDO = (mix(tone, vec3(1.0), 0.25 * arm) * arm * band * 1.5 + tone * lip * 0.9) * power;
	ALPHA = clamp(smoothstep(1.0, 0.25, r) * (0.72 - 0.35 * arm) * power, 0.0, 0.92);
}
"""
	## Aro grande de la carta potenciada: dos lineas, runas y picos entre ellas, que giran al reves que el sello.
	const RIM := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
uniform float t = 0.0;
uniform float open = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float line(float d, float w) { return smoothstep(w, w * 0.3, abs(d)) + 0.25 * smoothstep(w * 6.0, 0.0, abs(d)); }
void fragment() {
	vec2 q = (UV * 2.0 - 1.0) / max(open, 0.01);
	float r = length(q);
	float a = atan(q.y, q.x) + t * 0.5;
	float k = line(r - 0.955, 0.0085) + line(r - 0.835, 0.0065) + 0.5 * line(r - 0.985, 0.004);
	float g = a / 6.28318 * 40.0;
	vec2 c = vec2(fract(g), (r - 0.860) / 0.070);
	float id = floor(g);
	if (c.y > 0.0 && c.y < 1.0) {
		float bars = step(0.18, c.x) * step(c.x, 0.32) + step(0.62, c.x) * step(c.x, 0.76) * step(0.4, h(vec2(id, 1.0))) + step(abs(c.y - h(vec2(id, 2.0))), 0.10) * step(0.18, c.x) * step(c.x, 0.76);
		k += clamp(bars, 0.0, 1.0) * 0.8;
	}
	float p = abs(fract(a / 6.28318 * 8.0) - 0.5) * 2.0;          // picos hacia dentro
	float spike = 0.835 - 0.085 * pow(max(p, 0.0), 7.0);
	k += step(0.70, r) * line(r - spike, 0.007) * smoothstep(0.55, 0.75, p);
	ALBEDO = mix(tone, vec3(1.0), 0.28) * k * power * step(r, 1.0);
	ALPHA = 0.0;
}
"""
	var aim := 1.0                     # cuanto se gira hacia la carta que ataca: 0, de cara al jugador; 1, del todo
	var boost := 1.0                   # cuanto ha subido su ataque: 0, nada; 0.5, +500; 1, +1000 o mas
	var _grand: MeshInstance3D
	var _orb: MeshInstance3D
	var _swirl: MeshInstance3D
	var _tail := []
	var _orb_light: OmniLight3D


	func _navy() -> ShaderMaterial: return f.metal(Color(0.13, 0.23, 0.66), 0.22, 0.22, 0.86)
	func _ink() -> ShaderMaterial: return f.metal(Color(0.025, 0.035, 0.10), 0.40, 0.4, 0.75)
	func _red() -> ShaderMaterial: return f.metal(Color(0.88, 0.05, 0.10), 0.26, 0.10, 0.50)
	func _skin_() -> ShaderMaterial: return f.metal(Color(0.40, 0.58, 0.52), 0.55, 0.05, 0.10)
	func _hair() -> ShaderMaterial: return f.metal(Color(1.0, 0.74, 0.14), 0.38, 0.05, 0.35)
	func _glass() -> ShaderMaterial: return f.metal(Color(0.03, 0.62, 0.34), 0.06, 0.0, 0.55)


	## Circulo de quien sale en persona: crece con lo que haya subido la carta.
	func _circle() -> MeshInstance3D:
		var wide := lerpf(128.0, 206.0, boost)
		var rim := PlaneMesh.new()
		rim.size = Vector2(wide, wide) * S
		_grand = f.add(rim, f.paint(RIM, {"tone": tone}), Transform3D(Basis.IDENTITY, spot(0, 0, 1.6)), null, false)
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(wide, wide) * 0.80 * S
		return f.add(mesh, f.paint(Base.SEAL, {"tone": tone}), Transform3D(Basis.IDENTITY, spot(0, 0, 2.2)), null, false)


	func _conjure() -> void:
		_orb = f.add(ball(1.0, 48), f.paint(ORB, {"tone": tone}), Transform3D.IDENTITY, null, false)
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(2, 2) * S
		_swirl = f.add(mesh, f.paint(SWIRL, {"tone": tone}), Transform3D.IDENTITY, null, false)
		_tail = [laser(6.0, tone), laser(2.2, tone.lerp(Color.WHITE, 0.5))]
		_orb_light = f.lamp(Vector3.ZERO, tone, 0.0, 1.8)


	## Esfera en `place` con ese radio; el remolino, tumbado en `flat` y `wide` veces mayor.
	func _hold_orb(place: Vector3, radius: float, wide: float, swirl: float, flat := Basis.IDENTITY) -> void:
		_orb.visible = radius > 0.1
		_orb.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(radius, 0.01)), place)
		_swirl.visible = swirl > 0.01
		_swirl.transform = Transform3D(flat.scaled_local(Vector3(radius * wide, 1, radius * wide)), place)
		tune(_orb, {"t": now})
		tune(_swirl, {"t": now, "power": swirl})
		_orb_light.position = place + Vector3(0, 16, 0) * S
		_orb_light.light_energy = 0.5 * swirl


	## Cuerno, sombrero o garra: cuerpo liso que adelgaza por una curva. `flat`, cuanto se aplasta de frente (Z).
	func _taper(n: Node3D, p: Array, thick: float, thin: float, skin: Material, many := 18, power_ := 0.9, flat := 1.0, front := Vector3(0, 0, 1)) -> void:
		var sides := clampi(roundi(6.0 + 2.4 * maxf(thick, thin)), 8, 22)
		var round_ := PackedVector2Array()
		for k in sides: round_.append(Vector2.from_angle(TAU * k / sides))
		var points := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		for j in many + 1:
			var u := j / float(many)
			var c := curve(p[0], p[1], p[2], p[3], u)
			var way := (curve(p[0], p[1], p[2], p[3], minf(u + 0.02, 1.0)) - curve(p[0], p[1], p[2], p[3], maxf(u - 0.02, 0.0))).normalized()
			var x := front.cross(way).normalized()
			var z := way.cross(x)
			var r := lerpf(thick, thin, pow(u, power_))
			for k in sides:
				var a := round_[k]
				points.append((c + x * a.x * r + z * a.y * r * flat) * S)
				normals.append((x * a.x * flat + z * a.y).normalized())
				uvs.append(Vector2(k / float(sides), u))
		f.add(woven(points, normals, uvs, sides), skin, Transform3D.IDENTITY, n)


	## Tubo liso por los puntos (en unidades de la mesa).
	func _wire(n: Node3D, points: Array, thick: float, skin: Material) -> void:
		f.add(Forge.hose(points.map(func(p: Vector3) -> Vector3: return p * S), thick, 10), skin, Transform3D.IDENTITY, n)


	## Baculo de la carta de Kaiba (Arkana): vara azul noche con anillos rojos y cola en punta curva; la cabeza
	## es una cuna abierta hacia +Y con la esfera de cristal y dos puntas largas, ribeteada en rojo. Mira a +Z.
	func _build_staff(n: Node3D) -> void:
		var along := Basis(Vector3.RIGHT, PI / 2)
		f.add(loft([[-64, 1.5, 1.5, 1.5], [-30, 1.7, 1.7, 1.7], [10, 1.9, 1.9, 1.9], [20, 2.6, 2.6, 2.6], [24, 3.4, 3.4, 3.4]], 20), _navy(), Transform3D.IDENTITY, n)
		_taper(n, [Vector3(0, 0, -62), Vector3(0, 0, -72), Vector3(1.0, 0, -82), Vector3(7.5, 0, -95)], 2.6, 0.1, _navy(), 16, 0.8, 0.55, Vector3(0, 1, 0))
		for q: Array in [[-63.0, 2.5], [-57.0, 2.1], [-51.0, 2.1], [12.0, 2.5], [21.5, 3.5]]:
			f.add(f.ring(q[1], 0.75, 26), _red(), Transform3D(along, Vector3(0, 0, q[0]) * S), n)
		# La cuna: dos mitades de cascara, de `low` a `top` (angulo desde abajo), que se separan en dos puntas.
		var many := 34
		for s: float in [-1.0, 1.0]:
			var lip := []
			var split := []
			for skin in 2:
				var tool := Forge._start()
				for i in many + 1:
					var u := i / float(many)
					var z := lerpf(22, 92, u)
					var r := (lerpf(3.2, 8.2, smoothstep(0.0, 0.36, u)) if u < 0.36 else lerpf(8.2, 5.4, smoothstep(0.36, 1.0, u))) - 0.9 * skin
					var top := PI if u < 0.16 else lerpf(PI, 1.62, smoothstep(0.16, 0.34, u))
					var low := 0.0 if u < 0.44 else lerpf(0.0, 1.50, pow((u - 0.44) / 0.56, 1.25))
					top = lerpf(top, 1.52, smoothstep(0.55, 1.0, u))
					for k in 9:
						var a := lerpf(low, top, k / 8.0)
						var out := Vector3(s * sin(a), -cos(a), 0)
						tool.set_uv(Vector2(k / 8.0, u))
						tool.set_normal(out if skin == 0 else -out)
						tool.add_vertex((out * r + Vector3(0, 0, z)) * S)
						if skin == 0 and k == 8 and u >= 0.15: lip.append(out * (r - 0.4) + Vector3(0, 0, z))
						if skin == 0 and k == 0 and u >= 0.43: split.append(out * (r - 0.4) + Vector3(0, 0, z))
				for i in many:
					for k in 8:
						var q := i * 9 + k
						var order: Array = [q, q + 9, q + 10, q, q + 10, q + 1]
						if (s > 0.0) == (skin == 0): order.reverse()
						for j: int in order: tool.add_index(j)
				f.add(tool.commit(), _navy() if skin == 0 else _ink(), Transform3D.IDENTITY, n)
			_wire(n, lip, 0.85, _red())
			_wire(n, split, 0.70, _red())
			f.add(ball(0.8, 10), _red(), Transform3D(Basis.from_scale(Vector3(1, 1, 3.4)), (lip[-1] + Vector3(0, 0, 1.2)) * S), n)
		f.add(ball(7.0, 36), _glass(), Transform3D(Basis.IDENTITY, Vector3(0, 3.6, 46) * S), n)
		f.add(ball(1.5, 14), f.slot(1), Transform3D(Basis.from_scale(Vector3(1.0, 0.4, 0.7)), Vector3(-2.2, 9.9, 44) * S), n, false)   # brillo


	# Piezas de los que salen de cuerpo entero (el mago y Skull Knight).
	const FACED := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))   # placa que mira a +Z
	const TALL := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))    # torneado de pie
	var _limbs := {}


	func _plate(n: Node3D, points: Array, thick: float, skin: Material, at_: Vector3, tilt := Basis.IDENTITY, bevel := 0.8, shadow := true) -> void:
		var shape := PackedVector2Array()
		for p: Array in points: shape.append(Vector2(-p[0], p[1]))
		f.add(f.prism(shape, 0, thick, bevel, true), skin, Transform3D(tilt * FACED, at_ * S), n, shadow)


	## Placa con su ribete por todo el borde.
	func _trimmed(n: Node3D, points: Array, thick: float, skin: Material, edge: Material, at_: Vector3, tilt := Basis.IDENTITY, wide := 0.6) -> void:
		_plate(n, points, thick, skin, at_, tilt)
		var line := points.map(func(p: Array) -> Vector3: return at_ + tilt * Vector3(p[0], p[1], thick))
		line.append(line[0])
		for i in line.size() - 1:
			f.rod(line[i] * S, line[i + 1] * S, wide, edge, n)
			f.add(ball(wide, 8), edge, Transform3D(Basis.IDENTITY, line[i] * S), n)


	static func _both(points: Array, s: float) -> Array:
		return points.map(func(p: Array) -> Array: return [p[0] * s, p[1]])


	## Hombrera: cascara en punta hacia fuera (s*X), con ribete por su canto.
	func _shell(n: Node3D, rows: Array, s: float, at_: Vector3, tilt: float, skin: Material, edge: Material, wide := 0.75) -> void:
		var turn := Basis(Vector3.BACK, s * tilt) * Basis(Vector3(0, 0, -s), Vector3.UP, Vector3(s, 0, 0))
		f.add(loft(rows, 26), skin, Transform3D(turn, at_ * S), n)
		for k: float in [-1.0, 1.0]:
			_wire(n, rows.map(func(r: Array) -> Vector3: return at_ + turn * Vector3(k * r[1], r[4], r[0])), wide, edge)


	## Codo entre `a` y `c` con esos largos, doblado hacia `pole`.
	static func _bend(a: Vector3, c: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
		var way := c - a
		var far := clampf(way.length(), 0.1, l1 + l2 - 0.01)
		way = way.normalized()
		var u := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
		var side := (pole - way * pole.dot(way)).normalized()
		return a + way * u + side * sqrt(maxf(l1 * l1 - u * u, 0.0))


	func _limb(names: Array, shoulder: Vector3, wrist: Vector3, pole: Vector3) -> Vector3:
		var way := wrist - shoulder
		if way.length() > 36.5: wrist = shoulder + way.normalized() * 36.5
		var elbow := _bend(shoulder, wrist, 18.0, 19.0, pole)
		for k in 2:
			var a := [shoulder, elbow][k] as Vector3
			var b := [elbow, wrist][k] as Vector3
			var seg := Forge.span(a, b)
			_limbs[names[k]].transform = Transform3D(seg.basis.orthonormalized(), (a + b) * 0.5 * S)
		return wrist


	## Dedos hacia `way`, palma lo mas cerca posible de `palm`.
	static func _fingers(way: Vector3, palm: Vector3) -> Basis:
		var z := (palm - way * palm.dot(way)).normalized()
		return Basis(way.cross(z), way, z)


	## Tela con pliegues que ondea: de (alto, largo) y anchos de arriba y abajo; `bulge`, cuanto rodea el cuerpo hacia +Z.
	const CLOTH := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;" + Forge.NOISE + """
uniform vec3 deep : source_color = vec3(0.02, 0.03, 0.09);
uniform vec3 bright : source_color = vec3(0.11, 0.17, 0.48);
uniform vec3 edge : source_color = vec3(0.80, 0.05, 0.10);
uniform float t = 0.0;
uniform float gust = 0.0;
uniform float top = 51.0;
uniform float fall = 54.0;
uniform float w0 = 9.0;
uniform float w1 = 36.0;
uniform float bulge = -6.0;
uniform float folds = 9.0;
uniform float notch = 0.42;        // cuanto se acorta en el centro
uniform float teeth = 0.0;
varying float shade;
void vertex() {
	float u = UV.x * 2.0 - 1.0; float v = UV.y;
	float g = u * folds + sin(v * 3.0 - t * 2.2) * 0.8;
	float fold = sin(g) * (0.5 + 2.8 * v);
	float wide = mix(w0, w1 + 8.0 * gust, pow(max(v, 0.0), 0.8));
	VERTEX = vec3(u * wide + gust * 7.0 * v * sin(t * 5.0 + v * 4.0), top - fall * v + 16.0 * gust * v * v * abs(u), bulge * (1.0 - u * u * 0.8) * (1.0 + 0.5 * v) + fold + 2.4 * v * sin(v * 6.0 - t * 5.0)) * 0.01;
	shade = 0.42 + 0.42 * cos(g) + 0.18 * sin(g);
}
void fragment() {
	float u = UV.x * 2.0 - 1.0;
	float hem = 1.0 - notch * (1.0 - pow(abs(u), 1.4)) - teeth * abs(sin(u * 14.0));
	if (UV.y > hem) discard;
	float line = max(smoothstep(0.030, 0.012, hem - UV.y), smoothstep(0.945, 0.975, abs(u)));
	vec3 c = mix(deep, bright, clamp(shade * shade * 1.15, 0.0, 1.0));
	c = mix(c, edge * (0.45 + 0.75 * shade), line);
	c *= 0.88 + 0.24 * noise(UV * vec2(40.0, 60.0));
	ALBEDO = c;
}
"""


	func _cloth(parent: Node3D, look_: Dictionary) -> MeshInstance3D:
		var mesh: Mesh = f._kept(["k33 cloth"], func() -> Mesh:
			var plane := PlaneMesh.new()
			plane.size = Vector2(1, 1)
			plane.subdivide_width = 60
			plane.subdivide_depth = 24
			return plane)
		var item := f.add(mesh, f.paint(CLOTH, look_), Transform3D.IDENTITY, parent, false)
		item.custom_aabb = EVERYWHERE
		return item


class Champion extends Figure:
	var _body: Node3D
	var _seal: MeshInstance3D
	var _rise: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _eyes: ShaderMaterial          # slot 0: ojos y lineas de luz
	var _core: ShaderMaterial          # slot 1: lo que se enciende al cargar
	var _m := 1.0                      # lado del rival: -1, izquierda
	var _size := 0.86
	var _lit := 1.5                    # foco sobre el campeon
	var _yaw := 0.0
	var _hole: MeshInstance3D          # portal por el que asoman los de medio cuerpo


	func _summon(dress: Dictionary, size: float, glow: Color, burst := {}, fog := Color(0.20, 0.20, 0.24)) -> void:
		boost = dress.get("boost", 1.0)
		aim = dress.get("aim", 1.0)
		_m = -1.0 if _way.x <= 0.0 else 1.0
		_size = size
		_eyes = f.lamp_paint(glow, 1.4)
		_core = f.lamp_paint(tone.lerp(Color.WHITE, 0.35), 0.6)
		_seal = _circle()
		_rise = cubes(RISE, 80, shades(tone), {"shape": Vector3(26 + 34 * boost, 30, 90), "on": 0.0}, spot(0, 0, 6))
		_spark = sparks(200, _end + Vector3(0, 14, 0) * S, {"until": 0.10, "life": 0.7, "reach": 150.0, "spread": 1.2, "tone": tone, "power": 1.1}.merged(burst, true))
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 20, 0) * S, 200, tone, 0.0)
		_smoke = smoke(50, _end + Vector3(0, 4, 0) * S, {"tone": fog, "ring": 40.0, "until": 0.20, "life": 0.9, "climb": 34.0, "drift": 54.0, "size": 42.0, "power": 0.40})


	func _portal(wide := 92.0, hole := 0.30) -> void:
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(wide, wide) * S
		_hole = f.add(mesh, f.paint(SWIRL, {"tone": tone, "hole": hole}), Transform3D(Basis.IDENTITY, spot(0, 14, 2.8)), null, false)


	func _part(key: Array, make: Callable, parent: Node3D = null) -> Node3D:
		return f.model(["k34"] + key, make, Transform3D.IDENTITY, parent, [_eyes, _core])


	## Circulo, aro y cubos; se apagan con `until`.
	func _round(t: float, until := 1.66) -> void:
		var left := _left()
		tune(_seal, {"t": now, "open": lerpf(0.25, 1.0, land(t, 0.06, 0.30, 0.2)), "power": 0.80 * swell(t, 0.06, 0.2, until - 0.36, until) * left})
		tune(_grand, {"t": -now, "open": lerpf(0.4, 1.0, land(t, 0.16, 0.44, 0.35)), "power": 0.95 * swell(t, 0.16, 0.30, until - 0.36, until) * left})
		tune(_rise, {"t": now, "on": maxf(swell(t, 0.06, 0.12, 0.60, 1.10) * (0.4 + 0.6 * boost), swell(t, until - 0.24, until - 0.16, until - 0.04, until + 0.08)) * left})


	## De cara a quien mira, recostado: los pies en `foot` y la cabeza hacia el fondo. Devuelve cuanto ha salido.
	func _stand(t: float, foot := Vector3(0, 34, 4), deep := 118.0, sway := Basis.IDENTITY, lean := 0.68, until := 1.72, from := 0.04) -> float:
		var out := land(t, from, from + 0.26, 0.25) * (1.0 - smoothstep(until - 0.32, until, t)) * _left()
		var head := Vector3(0, sin(lean), -cos(lean))
		_yaw = atan2(_way.x, _way.y) * aim * smoothstep(0.30, 0.54, t) * (1.0 - smoothstep(until - 0.52, until - 0.30, t))
		var stand := Basis(Vector3.RIGHT, head, Vector3(0, cos(lean), sin(lean))) * Basis(Vector3.UP, _yaw) * sway * Basis(Vector3.BACK, 0.012 * sin(now * 2.6))
		_body.transform = Transform3D(stand.scaled_local(Vector3.ONE * _size), spot(foot.x, foot.y, foot.z) + head * (-deep * (1.0 - out) + 1.2 * sin(now * 3.1)) * _size * S)
		_body.visible = out > 0.02
		_white.light_energy = _lit * out
		if _hole != null: tune(_hole, {"t": now, "power": minf(out, 1.0)})
		return out


	## Direccion del mundo vista desde el cuerpo.
	func _inside(way: Vector3) -> Vector3:
		return (_body.transform.basis.inverse() * way).normalized()


	func _place_in(p: Vector3) -> Vector3:
		return _body.transform.affine_inverse() * p / S


	func _world(p: Vector3) -> Vector3:
		return _body.transform * (p * S)


	## Chispas, onda, humo, brillo y trozos de la carta; `b`, segundos desde el golpe.
	func _boom(b: float, glow := 0.26, late := 0.06, push := 44.0, jump := 40.0) -> void:
		tune(_spark, {"t": b})
		tune(_smoke, {"t": b - 0.08})
		_ripple(_wave, (b - 0.02) / 0.42, 0.8, 3.0, 1.4)
		Forge.dial(_halo, glow * swell(b, 0.0, 0.05, 0.14, 0.40) * _alive())
		if not _parts.is_empty(): _scatter(b - late if struck else -1.0, push, jump)
		_shine.light_energy = 0.45 * swell(b, 0.0, 0.05, 0.2, 0.5) * _alive()


	# --- piezas ---

	## Torneado de pie. Cada fila: [altura, medio ancho, hacia atras, hacia delante, corrimiento atras].
	func _turn(n: Node3D, rows: Array, skin: Material, at_ := Transform3D.IDENTITY, sides := 28, box_ := 1.0) -> void:
		f.add(loft(rows, sides, box_), skin, at_ * Transform3D(TALL, Vector3.ZERO), n)


	func _blob(n: Node3D, place: Vector3, size: Vector3, skin: Material, tilt := Basis.IDENTITY, shadow := true) -> void:
		f.add(ball(1.0, 26), skin, Transform3D(tilt * Basis.from_scale(size), place * S), n, shadow)


	## Nudo dado la vuelta: lo que cuelga de el mira hacia atras.
	func _rear(n: Node3D) -> Node3D:
		var back := Node3D.new()
		n.add_child(back)
		back.basis = Basis(Vector3.UP, PI)
		return back


	func _hoop(n: Node3D, place: Vector3, radius: float, thick: float, skin: Material, tilt := Basis.IDENTITY, shadow := true) -> void:
		f.add(f.ring(radius, thick, 40), skin, Transform3D(tilt, place * S), n, shadow)


	static func _shift(p: Vector3) -> Transform3D:
		return Transform3D(Basis.IDENTITY, p * S)


	## Lamina fina de dos caras con esa silueta, en el plano XY.
	func _sheet(n: Node3D, edge: PackedVector2Array, skin: Material, place := Vector3.ZERO, tilt := Basis.IDENTITY, bow := 0.0) -> void:
		var tool := Forge._start()
		for face_: float in [1.0, -1.0]:
			for p: Vector2 in edge:
				tool.set_uv(p * 0.01)
				tool.set_normal(Vector3(0, 0, face_))
				tool.add_vertex(Vector3(p.x, p.y, bow * sin(p.x * 0.09) + 0.05 * face_) * S)
		var list := Geometry2D.triangulate_polygon(edge)
		for i in range(0, list.size(), 3):
			var q := [list[i], list[i + 1], list[i + 2]]
			var turn := (edge[q[1]] - edge[q[0]]).cross(edge[q[2]] - edge[q[0]])
			if turn > 0.0: q.reverse()
			for j: int in q: tool.add_index(j)
			q.reverse()
			for j: int in q: tool.add_index(j + edge.size())
		f.add(tool.commit(), skin, Transform3D(tilt, place * S), n)


	## Pluma de acero a lo largo de +X, con su nervio de luz.
	func _feather(n: Node3D, place: Vector3, angle: float, long: float, wide: float, skin: Material, vein: Material = null) -> void:
		var shape := [[0, -0.55 * wide], [long * 0.45, -wide], [long * 0.86, -0.85 * wide], [long, 0], [long * 0.84, 0.6 * wide], [long * 0.45, 0.75 * wide], [0, 0.5 * wide]]
		var tilt := Basis(Vector3.BACK, angle)
		_plate(n, shape, 0.6, skin, place, tilt, 0.25)
		if vein != null: _plate(n, [[long * 0.18, -0.22], [long * 0.9, -0.12], [long * 0.9, 0.12], [long * 0.18, 0.22]], 0.95, vein, place, tilt, 0.05, false)


	## Mano abierta: los dedos a +Y, la palma a +Z. `nail`: uñas de otro material.
	func _grab(n: Node3D, skin: Material, fat := 1.0, long := 8.6, spread := 0.26, curl := 0.35, nail: Material = null) -> void:
		f.add(loft([[-1, 2.2, 1.5, 1.5], [3, 3.4, 1.7, 1.7], [7, 3.6, 1.4, 1.4], [8.4, 3.0, 0.9, 0.9]], 18, 0.8), skin, Transform3D(TALL * Basis.from_scale(Vector3.ONE * fat), Vector3.ZERO), n)
		for k in 5:
			var thumb := k == 4
			var a := 0.95 if thumb else (k - 1.5) * spread
			var way := Vector3(sin(a), cos(a), 0.12).normalized()
			var root := Vector3(2.4, 2.4, 0.4) * fat if thumb else Vector3((k - 1.5) * 1.75, 7.0, 0) * fat
			var l := long * ([0.88, 1.0, 1.0, 0.86, 0.80][k] as float)
			var mid := root + way * l * 0.55
			var tip := mid + (way + Vector3(0, 0, curl)).normalized() * l * 0.5
			_taper(n, [root, root.lerp(mid, 0.5), mid, tip], 1.1 * fat, 0.6 * fat, skin, 8)
			if nail != null:
				var on := (way + Vector3(0, 0, curl)).normalized()
				_taper(n, [tip - on * 0.8 * fat, tip + on * l * 0.18, tip + (on + Vector3(0, 0, 0.4)) * l * 0.32, tip + (on + Vector3(0, 0, 0.9)) * l * 0.44], 0.85 * fat, 0.05, nail, 8)


	## Puño alrededor de Z.
	func _knuckles(n: Node3D, skin: Material, fat := 1.0) -> void:
		_blob(n, Vector3.ZERO, Vector3(3.4, 3.4, 4.0) * fat, skin)
		for k in 4: f.add(f.tube(1.1 * fat, 1.1 * fat, 5.2 * fat, 12), skin, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 2.4, -3.0 + k * 2.0) * fat * S), n)


	## Brazo de dos tramos: nudos arm, cuff y hand + `key`; `way`, hacia donde van los dedos. Devuelve la muñeca.
	func _reach(key: String, shoulder: Vector3, wrist: Vector3, pole: Vector3, l1: float, l2: float, way: Vector3, palm: Vector3) -> Vector3:
		var far := wrist - shoulder
		if far.length() > (l1 + l2) * 0.985: wrist = shoulder + far.normalized() * (l1 + l2) * 0.985
		var elbow := _bend(shoulder, wrist, l1, l2, pole)
		for q: Array in [["arm", shoulder, elbow], ["cuff", elbow, wrist]]:
			var a: Vector3 = q[1]
			var b: Vector3 = q[2]
			_limbs[q[0] + key].transform = Transform3D(Forge.span(a, b).basis.orthonormalized(), (a + b) * 0.5 * S)
		if _limbs.has("hand" + key): _limbs["hand" + key].transform = Transform3D(_fingers(way.normalized(), palm), wrist * S)
		return wrist


	## Monta los dos brazos: L, el del lado contrario; R, el del rival.
	func _give_arms(name_: String, arm: Callable, cuff: Callable, hand: Callable) -> void:
		for k: String in ["L", "R"]:
			_limbs["arm" + k] = _part([name_, "arm"], arm, _body)
			_limbs["cuff" + k] = _part([name_, "cuff"], cuff, _body)
			if hand.is_valid(): _limbs["hand" + k] = _part([name_, "hand"], hand, _body)

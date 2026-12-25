extends "res://scenes/duel/duel_machine_kit_kaiba.gd"
## Golpe fuerte en la mesa de Kaiba (Pen de Kaiba, K22; duel_field_damage_kaiba.gd). Con «Blindaje roto»
## saltan cristales y chapas, y los cables cortados chisporrotean; con «Fallo del sistema», los hexagonos
## de la proyeccion. Lo que queda despues en la mesa es el hueco de su etapa, no esto.

const ENDS := 1.6
const GLASS_BIT := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 at;
uniform vec3 tone : source_color;
uniform float holo = 0.0;             // pieza de la proyeccion: el canto encendido
uniform float wide = 12.0;
uniform float fade = 1.0;
varying float shine;
void vertex() { shine = pow(clamp(dot(normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), normalize(vec3(-0.35, 0.8, 0.5))), 0.0, 1.0), 7.0); }
void fragment() {
	vec2 p = at + (UV - 0.5) * vec2(50.0, 72.0);
	vec3 c = texture(art, (p - vec2(230.0, 0.0)) / vec2(570.0, 600.0)).rgb;
	vec2 q = abs(UV - 0.5) * vec2(100.0, 144.0) / wide;
	c = mix(c, tone * 1.2, holo * (0.30 + 0.70 * smoothstep(0.62, 0.82, max(q.y, q.x * 0.866 + q.y * 0.5) / 0.866)));
	ALBEDO = mix(c * 1.15 + vec3(0.02, 0.06, 0.09) + vec3(0.75, 0.92, 1.0) * shine * 0.8, vec3(0.35, 0.85, 1.0) * 1.3, COLOR.r);
	if (fade < 1.0 && fract(sin(dot(floor(UV * 60.0), vec2(12.9, 78.2))) * 437.5) > fade) discard;
}
"""
var _bits := []
var _wires := []                      # nodo, giro, de donde sale, cuanto se abre, altura, chispa
var _flash := Vector2(0.55, 1.5)      # halo y luz del estallido
var _arcs := []
var _spark: MultiMeshInstance3D
var _ice: MultiMeshInstance3D
var _smoke: MultiMeshInstance3D
var _rings := []
var _halo: MeshInstance3D
var _lamp: OmniLight3D
var _under: OmniLight3D


## `struck`: el golpe de un ataque directo (duel_attack_kaiba.gd). Destella menos, que ya lo hace el del
## monstruo, y los cables salen del borde del hueco que se queda abierto.
func _init(forge: Forge, place: Vector2, ground: Texture2D, system: bool, force: float, struck := false) -> void:
	super(forge, place, Digital.CYAN)
	if struck: _flash = Vector2(0.10, 0.8)
	f._rng.seed = randi()
	var r := f._rng
	for i in 78 if system else 62:
		var a := r.randf() * TAU
		var d := (4.0 + 44.0 * sqrt(r.randf())) * force
		var here := place + Vector2(cos(a), sin(a) * 0.9) * d
		var size := 3.5 + 9.5 * pow(r.randf(), 1.6)
		var poly := PackedVector2Array()
		var many := 3 + r.randi() % 3
		if system:
			size = 6.0 + 2.6 * r.randf()
			poly = Forge.ngon(size, 6)
		else: for k in many: poly.append(Vector2(cos((k + r.randf() * 0.6) * TAU / many), sin((k + r.randf() * 0.6) * TAU / many)) * size * (0.7 + 0.5 * r.randf()))
		var metal := i % 7 == 3 and not system
		var item: MeshInstance3D
		if metal: item = f.add(f.prism(Forge.octagon(size, size * 0.6, size * 0.2), -1.4, 1.4, 0.7, true), f.metal(Forge.SHELL if i % 2 else Forge.STEEL, 0.28, 0.8, 0.85))
		else:
			if Geometry2D.triangulate_polygon(poly).is_empty(): continue
			item = piece(poly, f.paint(GLASS_BIT, {"art": ground, "at": here, "tone": tone, "holo": float(system) * (0.35 + 0.65 * r.randf()), "wide": size * 2.0}), null)
		var out := Vector3(cos(a), 0, sin(a) * 0.9) * (26.0 + 110.0 * r.randf() * (1.1 - d / 60.0)) + Vector3(0, 95.0 + 190.0 * r.randf() * (1.15 - d / 60.0), 0)
		_bits.append([item, Forge.place(here.x, here.y, 0.5), out, Vector3(r.randf() - 0.5, r.randf() - 0.5, r.randf() - 0.5).normalized(), (3.0 + 9.0 * r.randf()) * (1 if r.randf() < 0.5 else -1), d / 48.0, metal])
	# Cables arrancados: suben del hueco y se retuercen.
	for i in 0 if system else 6:
		var shade_: Color = [Color(0.72, 0.05, 0.04), Color(0.05, 0.22, 0.75), Color(0.85, 0.55, 0.05)][i % 3]
		var wire := f.add(ArrayMesh.new(), f.metal(shade_, 0.36, 0.2, 0.15))
		var wide := 15.0 + 7.0 * r.randf()
		var tall := 30.0 + 18.0 * r.randf()
		_wires.append([wire, i * TAU / 6 + 0.4] + ([36.0 * force, wide * 0.7, tall * 0.8] if struck else [wide * 0.6, wide * 1.4, tall]) + [f.halo(Vector3.ZERO, 30, ICE, 0.0)])
	for i in 0 if system else 4: _arcs.append(bolt(Vector3.ZERO, Vector3.ONE, 5.0, 2.2, Color(0.55, 0.85, 1.0)))
	_spark = sparks(120 if system else 300, spot(0, 0, 3), {"tone": RED if system else AMBER, "reach": 190.0, "spread": 1.0, "life": 0.8, "until": 0.10, "wide": 0.6, "fall": 95.0})
	_ice = sparks(330 if system else 170, spot(0, 0, 3), {"tone": Digital.CYAN.lerp(Color.WHITE, 0.3), "reach": 120.0, "spread": 1.0, "life": 0.6, "until": 0.06, "wide": 0.5, "fall": 60.0})
	_smoke = smoke(34, spot(), {"tone": Color(0.20, 0.23, 0.28), "power": 0.22 if system else 0.55, "until": 0.30, "life": 1.1, "climb": 46.0, "drift": 52.0, "size": 40.0, "ring": 10.0})
	for i in 2: _rings.append(f.add(f.ring(1.0, 0.012 - i * 0.005, 96), f.ray_paint(Digital.CYAN.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))
	_halo = f.halo(spot(0, 0, 12), 230, Color(0.60, 0.85, 1.0), 0.0)
	_lamp = f.lamp(spot(0, 0, 34), Color(0.6, 0.9, 1.0) if system else Color(1.0, 0.75, 0.5), 0.0, 3.4)
	_under = f.lamp(spot(0, 0, 8), Color(0.15, 0.75, 1.0) if system else Color(1.0, 0.35, 0.10), 0.0, 1.2)


func pose(t: float) -> void:
	if f.alone: power(swell(t, 0.0, 0.03, 1.2, ENDS))   # si trabaja una maquina, la luz la lleva ella
	for b: Array in _bits:
		var u := maxf(t - b[5] * 0.05, 0.0)
		var p: Vector3 = b[1] + (b[2] as Vector3) * u * S - Vector3(0, 250.0 * u * u, 0) * S
		var rest := p.y < 0.01 and u > 0.05
		if rest: p.y = 0.01
		b[0].visible = u > 0.0 and u < 1.35
		var size := 1.0 - smoothstep(1.0, 1.35, u)
		b[0].transform = Transform3D((Basis(b[3], b[4] * u) if not rest else Basis(Vector3.UP, b[4])) * Basis.from_scale(Vector3.ONE * maxf(size, 0.01)), p)
	for i in _wires.size():
		var w: Array = _wires[i]
		var up := land(t, 0.05, 0.30, 1.8) * (1.0 - smoothstep(1.0, 1.4, t))
		w[0].visible = up > 0.02
		var points := []
		var way := Vector3(cos(w[1]), 0, sin(w[1]))
		for k in 25:
			var q := k / 24.0
			var bend := sin(t * 9.0 + i * 1.7 + q * 3.0) * 7.0 * q
			points.append(spot() + (way * (w[2] + w[3] * q * q + 5.0 * q) + Vector3(-way.z, 0, way.x) * bend + Vector3(0, (sin(q * 2.3) * w[4]) * up - 6.0, 0)) * S)
		w[0].mesh = Forge.hose(points, 1.3, 8)
		w[5].position = points[24]
		Forge.dial(w[5], (1.1 if sin(t * 53.0 + i * 2.1) > 0.0 else 0.2) * up)
	for i in _arcs.size():
		var a: Vector3 = _wires[i][5].position
		var b: Vector3 = _wires[(i + 2) % 6][5].position if i % 2 == 0 else spot(cos(i * 2.0) * 34, sin(i * 2.0) * 34, 1)
		tune(_arcs[i], {"t": t, "a": a / S, "b": b / S})
		Forge.dial(_arcs[i], 1.3 * swell(t, 0.12, 0.2, 0.75, 1.0) * float(sin(t * 37.0 + i * 2.6) > -0.4))
	tune(_spark, {"t": t})
	tune(_ice, {"t": t})
	tune(_smoke, {"t": t - 0.05})
	for i in 2:
		var u := clampf((t - i * 0.06) / 0.6, 0.0, 1.0)
		var wide := 14.0 + 260.0 * (1.0 - pow(1.0 - u, 2.2))
		_rings[i].transform = Transform3D(Basis.from_scale(Vector3(wide, 8, wide)), spot(0, 0, 2))
		Forge.dial(_rings[i], 1.1 * swell(u, 0.0, 0.04, 0.2, 0.9))
	Forge.dial(_halo, _flash.x * swell(t, 0.0, 0.02, 0.05, 0.22))
	_lamp.light_energy = _flash.y * swell(t, 0.0, 0.02, 0.08, 0.5)
	_under.light_energy = 0.6 * swell(t, 0.02, 0.1, 0.8, 1.3)

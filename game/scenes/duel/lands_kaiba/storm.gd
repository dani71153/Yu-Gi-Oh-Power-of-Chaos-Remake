extends "res://scenes/duel/lands_kaiba/land.gd"
## Los campos con relampagos: Umiiruka (su luz, y un rayo con cada golpe) y Mystic Plasma Zone (con rayos a
## todas horas, `arcs`).

## Un rayo: una cinta por rama. UV, el lado y la fuerza; UV2, cuanto se aparta de su linea en pantalla (en la
## normal no cabe: Godot la deja siempre de largo uno).
const BOLTS := """
shader_type spatial;
render_mode blend_add, unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform float power = 1.0;
uniform vec3 halo = vec3(0.26, 0.20, 1.0);
varying vec2 at;
void vertex() {
	vec4 base = seen(VERTEX);
	vec2 side = UV2;
	VERTEX = base.xyz + vec3(side.x / 285.0 * aspect, -side.y / 300.0, 0.0) * -base.z;
	at = UV;
}
void fragment() {
	float r = abs(at.x);
	ALBEDO = mix(halo, vec3(1.0), smoothstep(0.34, 0.06, r));
	ALPHA = (smoothstep(0.30, 0.10, r) + pow(max(1.0 - r, 0.0), 3.0) * 0.45) * at.y * power;
}
"""
const REDRAW := 0.055              # segundos que dura cada dibujo de un rayo

var light := 1.0                   # lo que alumbra cada relampago
var arcs := false
var halo := Color(0.26, 0.20, 1.0)
var _bolt := {"left": 0.0, "next": 1.0}
var _ribbon: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func build(relief: Node2D, root: Node3D, common: Dictionary) -> Array:
	var paints := super(relief, root, common)
	if not (arcs and relief.moves or lives): return paints
	_ribbon = MeshInstance3D.new()
	_ribbon.mesh = ImmediateMesh.new()
	_ribbon.visible = false
	paints.append(relief._paint(BOLTS % relief.COMMON, common.merged({"halo": Vector3(halo.r, halo.g, halo.b)})))
	relief._put(_ribbon, paints[-1], root)
	return paints


func shaders(relief: Node2D) -> Array: return super(relief) + [BOLTS % relief.COMMON]


func stir(relief: Node2D, paints: Array, delta: float) -> void:
	_bolt["left"] = maxf(float(_bolt["left"]) - delta * relief._pace, 0.0)
	if relief.moves:
		_bolt["next"] = float(_bolt["next"]) - delta * relief._pace
		if float(_bolt["next"]) <= 0.0:
			var side := _rng.randf()
			var a := Vector2(_rng.randf_range(30, 200), _rng.randf_range(-60, 330)) if side < 0.4 else Vector2(_rng.randf_range(840, 990), _rng.randf_range(-60, 400)) if side < 0.8 else Vector2(_rng.randf_range(200, 850), _rng.randf_range(-130, -20))
			var b := a + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(70, 150)
			strike(Vector3(a.x, a.y, -16), Vector3(b.x, b.y, -24), 46.0, 3.4, arcs)
	var left: float = _bolt["left"]
	var flash := pow(left / 0.42, 1.6) * (0.55 + 0.45 * sin(left * 90.0)) if left > 0.0 else 0.0
	var spot: Vector3 = _bolt.get("a", Vector3(relief.CENTER.x, relief.CENTER.y, 0))
	for paint: ShaderMaterial in paints:
		paint.set_shader_parameter("flash", flash * float(_bolt.get("light", light)))
		if arcs: paint.set_shader_parameter("flash_at", Vector2(spot.x, spot.y))
	if _ribbon == null or not is_instance_valid(_ribbon): return
	_ribbon.visible = left > 0.0 and _bolt.get("seen", false)
	_bolt["redraw"] = float(_bolt.get("redraw", 0.0)) - delta
	if not _ribbon.visible or float(_bolt["redraw"]) > 0.0: return
	_bolt["redraw"] = REDRAW
	draw(relief, _ribbon.mesh, _bolt["a"], _bolt["b"], _bolt["arc"], _bolt["wide"], 3)


## Un relampago en el paisaje de `a` a `b`, con su rayo si `seen`.
func strike(a: Vector3, b: Vector3, arc: float, wide: float, seen: bool, bright := light) -> void:
	_bolt = {"left": 0.42, "next": _rng.randf_range(1.1, 3.2) if arcs else _rng.randf_range(6.0, 13.0), "redraw": 0.0, "a": a, "b": b, "arc": arc, "wide": wide, "seen": seen, "light": bright}


## Dibuja un rayo con `twigs` ramas sueltas, mas cortas y finas.
func draw(relief: Node2D, mesh: ImmediateMesh, a: Vector3, b: Vector3, arc: float, wide: float, twigs: int) -> void:
	mesh.clear_surfaces()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := _branch(relief, mesh, a, b, arc, wide, 1.0)
	var far_ := clampf(a.distance_to(b) / 110.0, 0.25, 1.6)
	for i in twigs:
		var at: Vector3 = line[_rng.randi_range(4, line.size() - 5)]
		_branch(relief, mesh, at, at + Vector3(_rng.randf_range(-60, 60), _rng.randf_range(-45, 45), _rng.randf_range(-40, 10)) * far_, 16.0 * minf(far_, 1.0), wide * 0.5, 0.6)
	mesh.surface_end()


## Una rama: sube en arco entre dos puntos, quebrada. Devuelve sus puntos.
func _branch(relief: Node2D, mesh: ImmediateMesh, a: Vector3, b: Vector3, arc: float, wide: float, power: float) -> Array:
	var many := 22
	var points := []
	var drift := Vector3.ZERO
	for i in many + 1:
		var u := float(i) / many
		drift = drift * 0.72 + Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * a.distance_to(b) * 0.022
		points.append(a.lerp(b, u) + Vector3(0, 0, arc * sin(PI * u)) + drift * sin(PI * u) * 2.0)
	var h: Basis = relief._style["to_screen"]
	var flat := points.map(func(p: Vector3) -> Vector2:
		var q: Vector3 = h * Vector3(p.x, p.y, 1.0) + relief._style["up"] * p.z
		return Vector2(q.x, q.y) / q.z)
	for i in many:
		var side: Vector2 = (flat[i + 1] - flat[i]).orthogonal().normalized() * wide
		var along: Vector2 = (flat[i + 1] - flat[i]).normalized() * wide * 0.2
		for corner: Array in [[i, 1, -1], [i, -1, -1], [i + 1, 1, 1], [i + 1, 1, 1], [i, -1, -1], [i + 1, -1, 1]]:
			var off: Vector2 = side * corner[1] + along * corner[2]
			mesh.surface_set_uv(Vector2(corner[1], power))
			mesh.surface_set_uv2(off)
			mesh.surface_add_vertex(points[corner[0]])
	return points

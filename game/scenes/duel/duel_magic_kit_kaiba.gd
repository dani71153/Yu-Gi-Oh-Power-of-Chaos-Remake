extends "res://scenes/duel/duel_machine_kit_kaiba.gd"
## Taller de las variaciones de magias y trampas de Kaiba (Pen de Kaiba, K31): lo que comparten las maquinas de
## duel_magic_*_kaiba.gd. Ruido para sus shaders, la luz blanca que las perfila, chapa teñida y una superficie
## de revolucion que cada shader deforma. Todas llevan FREE (el duelo puede seguir) y ENDS; las que esperan al
## motor, ademas, HOLD.

const NOISE3 := """
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
"""
const GLASSY := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;\n"

var _key: OmniLight3D


## Luz blanca de estudio; cada maquina la enciende con su energia.
func key(x := 0.0, y := 120.0, high := 190.0, reach := 5.0) -> void:
	_key = f.lamp(spot(x, y * facing, high), Color(0.95, 0.96, 1.0), 0.0, reach)


## Chapa teñida, para que no todo sea el mismo gris.
func plate(color := Color(0.70, 0.77, 0.84), rough := 0.36) -> ShaderMaterial:
	return f.metal(color, rough, 0.45, 0.85)


## Superficie de revolucion con UV (giro, altura): la coloca el shader.
func skin(around: int, along: int, code: String, values: Dictionary) -> MeshInstance3D:
	var mesh: Mesh = f._kept(["skin", around, along], func() -> Mesh:
		var tool := Forge._start()
		for i in along + 1:
			for k in around + 1:
				tool.set_uv(Vector2(k / float(around), i / float(along)))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3.ZERO)
		for i in along:
			for k in around:
				var q := i * (around + 1) + k
				for j: int in [q, q + 1, q + around + 2, q, q + around + 2, q + around + 1]: tool.add_index(j)
		return tool.commit())
	var item := f.add(mesh, f.paint(code, values), Transform3D.IDENTITY, null, false)
	item.custom_aabb = EVERYWHERE
	return item


## Los cubos en que se deshace una carta que ya esta en el aire: salen de donde este.
func melt(bits: MultiMeshInstance3D, age: float, from: Transform3D) -> void:
	tune(bits, {"t": age, "from": from.origin / S, "pose": from.basis})

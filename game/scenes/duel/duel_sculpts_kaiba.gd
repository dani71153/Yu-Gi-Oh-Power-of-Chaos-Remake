extends RefCounted
## Figuras esculpidas en Blender (guias/modelos.md): un .glb con esqueleto y una animacion que dura lo que el
## ataque, y dos texturas: color con su sombra, y relieve (normal en rojo y verde, aspereza en azul).
##
## Leer y descodificar cuesta decimas de segundo, asi que se hace en un hilo (`warm`) antes de que haga falta.
## `body` da una copia lista para colgar; si nadie la pidio antes, espera a que termine de leerse.

const ROOM := "res://assets/models/"
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")

## Piel, pelaje, madera y metal. El rojo del vertice dice que es metal; el verde, que es piel o pelaje; el azul, que se enciende.
const SKIN := """
shader_type spatial;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float lift = 1.0;
uniform float wake = 1.5;           // cuanto se aclara lo oscuro
uniform vec3 warm = vec3(1.0);     // tinte de la piel y el pelaje
uniform float glow = 1.0;           // lo que se enciende (azul del vertice): ojos
uniform float enamel = 1.0;         // lo que queda de la chapa pintada y del acero negro: la mesa los enciende; el cuero, la mitad
uniform float gloss = 0.0;          // focos de taller reflejados en el metal
uniform vec3 rim : source_color = vec3(0.55, 0.62, 0.80);
void fragment() {
	vec3 r = texture(relief, UV).rgb;
	// La base de la normal se saca de la pantalla: asi el modelo no carga con tangentes.
	vec3 p1 = dFdx(VERTEX), p2 = dFdy(VERTEX);
	vec2 u1 = dFdx(UV), u2 = dFdy(UV);
	vec3 n = normalize(NORMAL);
	vec3 a = cross(p2, n), b = cross(n, p1);
	vec3 t = a * u1.x + b * u2.x, s = a * u1.y + b * u2.y;
	float k = inversesqrt(max(max(dot(t, t), dot(s, s)), 1e-20));
	vec2 q = r.xy * 2.0 - 1.0;
	NORMAL = normalize((t * q.x - s * q.y) * k + n * sqrt(max(1.0 - dot(q, q), 0.04)));
	// Sobre esta mesa el pelaje oscuro se pierde y la piel clara se quema: se acercan.
	vec3 c = texture(skin, UV).rgb * mix(vec3(1.0), warm, COLOR.g);
	float bright = dot(c, vec3(0.3, 0.6, 0.1));
	ALBEDO = c * lift * mix(mix(wake, 0.60, smoothstep(0.03, 0.42, bright)), mix(1.15, 0.56, smoothstep(0.40, 0.72, bright)), COLOR.r);
	float top = max(c.r, max(c.g, c.b));
	float painted = COLOR.r * smoothstep(0.55, 0.80, 1.0 - (c.r + c.g + c.b - top - min(c.r, min(c.g, c.b))) / max(top, 0.001));
	ALBEDO *= mix(1.0, enamel, max(painted, COLOR.r * smoothstep(0.22, 0.12, top))) * mix(1.0, enamel, 0.6 * (1.0 - COLOR.r) * (1.0 - COLOR.g) * (1.0 - COLOR.b));
	METALLIC = COLOR.r * 0.80;
	ROUGHNESS = clamp(r.b, mix(0.12, 0.36, COLOR.r), 1.0);
	SPECULAR = 0.45;
	EMISSION = rim * ALBEDO * pow(1.0 - clamp(dot(NORMAL, normalize(VIEW)), 0.0, 1.0), 3.0) * COLOR.g * 0.8 + c * COLOR.b * glow * 3.0;
	if (gloss > 0.0) {
		vec3 v = reflect(-normalize(VIEW), NORMAL);
		float lamps = smoothstep(0.66, 0.94, dot(v, vec3(-0.44, 0.70, 0.56))) + 0.5 * smoothstep(0.80, 0.98, dot(v, vec3(0.76, 0.20, 0.62)));
		EMISSION += COLOR.r * gloss * lamps * (0.10 + 0.90 * smoothstep(0.10, 0.40, top)) * mix(c / max(top, 0.05), vec3(1.0, 0.86, 0.80), painted * 0.45);
	}
}
"""
## Mechones: el color viene en los vertices y las hebras, del largo de la cinta.
const HAIR := """
shader_type spatial;
render_mode cull_disabled;
uniform float lift = 1.0;
float h(float x) { return fract(sin(x * 78.233) * 43758.5453); }
void fragment() {
	float x = UV.x * 9.0;
	float strand = mix(h(floor(x)), h(floor(x) + 1.0), smoothstep(0.0, 1.0, fract(x)));
	strand = mix(strand, 0.5, smoothstep(0.4, 1.2, fwidth(x)));      // de lejos, sin puntos
	ALBEDO = COLOR.rgb * mix(0.55, 1.35, strand) * mix(lift, 2.0 - lift, smoothstep(0.25, 0.60, COLOR.g));      // lo claro no se quema
	ROUGHNESS = 0.52 + 0.2 * strand;
	SPECULAR = 0.4;
}
"""

static var _known := {}              # nombre -> {task, tree, color, relief}


## Empieza a leerlas en un hilo; suelta las que no esten en la lista.
static func ready_for(names: Array) -> void:
	for name: String in _known.keys():
		if name not in names: _drop(name)
	for name: String in names: warm(name)


static func warm(name: String) -> void:
	if _known.has(name): return
	var made := {}
	_known[name] = made
	made["task"] = WorkerThreadPool.add_task(_read.bind(name, made), false, "figura " + name)


static func forget() -> void: ready_for([])


static func knows(name: String) -> bool: return _known.has(name)


static func loaded(name: String) -> bool:
	return _known.has(name) and (int(_known[name]["task"]) < 0 or WorkerThreadPool.is_task_completed(_known[name]["task"]))


static func _drop(name: String) -> void:
	var made: Dictionary = _known[name]
	_wait(made)
	if made.has("tree"): made["tree"].free()
	_known.erase(name)


static func _wait(made: Dictionary) -> void:
	if int(made.get("task", -1)) >= 0: WorkerThreadPool.wait_for_task_completion(made["task"])
	made["task"] = -1


static func _read(name: String, made: Dictionary) -> void:
	for part: Array in [["skin", "_color.webp"], ["relief", "_relief.jpg"]]:
		var bytes := FileAccess.get_file_as_bytes(ROOM + name + part[1])
		var image := Image.new()
		if bytes.is_empty() or (image.load_webp_from_buffer(bytes) if part[0] == "skin" else image.load_jpg_from_buffer(bytes)) != OK: return
		image.generate_mipmaps()
		made[part[0]] = ImageTexture.create_from_image(image)
	var state := GLTFState.new()
	var paper := GLTFDocument.new()
	if paper.append_from_buffer(FileAccess.get_file_as_bytes(ROOM + name + ".glb"), "", state) == OK: made["tree"] = paper.generate_scene(state, 60.0)


## Copia de la figura colgada de `parent`: {node, play, skeleton, skin, hair}; vacio si falta algun archivo.
static func body(forge: Forge, name: String, parent: Node3D) -> Dictionary:
	warm(name)
	var made: Dictionary = _known[name]
	_wait(made)
	if not made.has("tree"): return {}
	var node: Node3D = made["tree"].duplicate()
	var paints := {"Piel": forge.paint(SKIN, {"skin": made["skin"], "relief": made["relief"]}), "Pelo": forge.paint(HAIR)}
	for item: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false): item.material_override = paints["Pelo" if item.name.begins_with("Pelo") else "Piel"]
	parent.add_child(node)
	var play: AnimationPlayer = node.find_children("*", "AnimationPlayer", true, false)[0]
	play.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	play.play(play.get_animation_list()[0])
	return {"node": node, "play": play, "skeleton": node.find_children("*", "Skeleton3D", true, false)[0], "skin": paints["Piel"], "hair": paints["Pelo"]}


## Donde esta ahora un punto pegado a un hueso, en el mundo de la figura (sin global_position: ver guias/ataques.md).
static func spot_of(figure: Dictionary, bone: String, at: Vector3, top: Node3D) -> Vector3:
	var skeleton: Skeleton3D = figure["skeleton"]
	var p := skeleton.get_bone_global_pose(skeleton.find_bone(bone)) * at
	var node: Node3D = skeleton
	while node != null:
		p = node.transform * p
		if node == top: break
		node = node.get_parent() as Node3D
	return p

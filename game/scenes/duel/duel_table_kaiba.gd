extends Node
## Mesas de Kaiba en 3D (Pen de Kaiba, K54; LauncherSettings.table_depth): el suelo de juego va hundido y los
## montones, arriba en la orilla. Ocupa el sitio de la mesa plana en DuelCamera.tilt_field: por debajo sigue el
## paisaje de las magias de campo (duel_relief_kaiba.gd) y por encima, lo que se dibuja en el campo.
##
## Cada mesa es un modelo de Blender en sencillo con sus fotos proyectadas encima: una desde la camara del
## duelo, otra desde arriba para lo que aquella no ve, y la de lo que hay debajo. Sus datos estan en
## tables_kaiba/. Como la camara no se mueve, el modelo se dibuja una sola vez y queda como una imagen.
##
## La altura de la orilla la sabe DuelCamera (`ledge`): lo que va a un monton sube solo.

const TABLES := {
	"arena": preload("res://scenes/duel/tables_kaiba/arena.gd"),
	"torre": preload("res://scenes/duel/tables_kaiba/torre.gd"),
	"virtual": preload("res://scenes/duel/tables_kaiba/virtual.gd"),
	"orbital": preload("res://scenes/duel/tables_kaiba/orbital.gd"),
	"cubo": preload("res://scenes/duel/tables_kaiba/cubo.gd"),
	"steel": preload("res://scenes/duel/tables_kaiba/steel.gd"),
}
const Eyes := preload("res://scenes/duel/tables_kaiba/eyes.gd")
const PATH := "res://assets/tables/%s"
const FieldVisual := preload("res://scenes/duel/duel_field_visual.gd")
const ModernField := preload("res://scenes/duel/duel_modern_field.gd")
const Relief := preload("res://scenes/duel/duel_relief_kaiba.gd")
const TALLEST := 1440              # filas como mucho de la imagen del modelo
const CELL_NEAR := 511.0           # borde de delante de la ultima fila de casillas
const PILE := 22.0                 # lo que mide un mazo
const ROOM := Vector2(234, 796)    # entre que bordes de la pantalla caben
const LEAST := 0.34                # lo minimo que se aplana con una camara muy baja

const BODY := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled%s;
%s
uniform sampler2D shot : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D above : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D high_ : filter_linear, repeat_disable;
uniform vec4 shot_x; uniform vec4 shot_y; uniform vec4 shot_w;
uniform vec4 above_x; uniform vec4 above_y; uniform vec4 above_w;
uniform vec2 low;
uniform float deep_ = 1.0;
uniform float glass = 1.0;
uniform bool bare = false;         // sobre un paisaje: sin patas
varying vec3 at;
vec2 on(vec3 p, vec4 x, vec4 y, vec4 w) { vec4 q = vec4(p, 1.0); return vec2(dot(x, q), dot(y, q)) / dot(w, q); }
void vertex() {
	at = VERTEX;
	VERTEX = seen(vec3(at.xy, at.z * deep_)).xyz;
}
void fragment() {
	if (bare && at.z < -62.0) discard;
	vec2 a = on(at, shot_x, shot_y, shot_w), b = on(at, above_x, above_y, above_w);
	// Lo que en la primera foto queda detras de algo mas alto se toma de la de arriba.
	float hidden = smoothstep(2.0, 4.0, textureLod(high_, a, 0.0).r * low.y + low.x - at.z);
	vec4 c = mix(texture(shot, a), texture(above, b), hidden);
	ALBEDO = c.rgb;%s
}
"""
## La pantalla de la mesa: lo de debajo, el modelo y lo pintado en el campo, subido por la pared y la orilla.
const SCREEN := """
shader_type canvas_item;
render_mode blend_premul_alpha;
uniform sampler2D field : filter_linear, repeat_disable;     // lo pintado: brillos, grietas, sellos
uniform sampler2D body : filter_linear, repeat_disable;
uniform sampler2D town : filter_linear_mipmap, repeat_disable;
uniform sampler2D soil : filter_linear_mipmap, repeat_disable;       // suelo dibujado de una magia de campo, sin relieve
uniform sampler2D soil_before : filter_linear_mipmap, repeat_disable;
uniform mat3 to_table;
uniform mat3 to_ledge;
uniform mat3 to_town;
uniform vec4 town_x; uniform vec4 town_y; uniform vec4 town_w;
uniform vec3 haze : source_color;
uniform float lamps = 2.6;
uniform vec4 play;
uniform vec2 kinds = vec2(0.0);    // que hay debajo, antes y ahora: 0 la ciudad, 1 un paisaje (no se pinta), 2 un suelo dibujado
uniform vec4 wave = vec4(0.0);     // por donde va el cambio: centro, radio y 1, o 0 y cuanto lleva
uniform vec4 front = vec4(0.0);    // las pone duel_relief_kaiba.gd
uniform vec4 stain = vec4(0.0);
uniform vec4 stained = vec4(0.0);
vec2 land(mat3 m, vec2 p) { vec3 h = m * vec3(p, 1.0); return h.xy / max(h.z, 0.00001); }
float mirror(float v, float lo, float hi) { float n = hi - lo, m = mod(v - lo, 2.0 * n); return lo + (m < n ? m : 2.0 * n - m); }
vec4 city(vec2 s) {
	vec3 h = to_town * vec3(s, 1.0);
	if (h.z <= 0.00002) return vec4(haze, 1.0);
	vec4 q = vec4(h.xy / h.z, TOWN, 1.0);
	float w = dot(town_w, q);
	vec2 uv = vec2(dot(town_x, q), dot(town_y, q)) / max(w, 0.001);
	float away = w <= 0.5 ? 1.0 : smoothstep(0.10, -0.75, uv.y);
	return vec4(mix(texture(town, vec2(mirror(uv.x, 0.003, 0.997), mirror(uv.y, 0.003, 0.997))).rgb, haze, away), 1.0);
}
vec4 floor_(sampler2D t, vec2 p) {
	return vec4(texture(t, vec2(mirror(p.x - 230.0, 2.0, 568.0) / 570.0, mirror(p.y, 2.0, 598.0) / 600.0)).rgb, 1.0);
}
float oct(vec2 p, float grow) {    // negativo dentro del suelo de juego
	vec2 d = abs(p - vec2(230.0, 0.0) - play.xy) - play.zw - grow;
	return max(max(d.x, d.y), (d.x + d.y + 16.0) * 0.707);
}
void fragment() {
	vec2 s = vec2(230.0, 0.0) + UV * vec2(570.0, 600.0);
	vec2 p = land(to_table, s), q = land(to_ledge, s);
	vec4 was = kinds.x < 0.5 ? city(s) : kinds.x < 1.5 ? vec4(0.0) : floor_(soil_before, p);
	vec4 now = kinds.y < 0.5 ? city(s) : kinds.y < 1.5 ? vec4(0.0) : floor_(soil, p);
	float come = wave.w > 0.5 ? smoothstep(0.0, 14.0, wave.z - distance(p, wave.xy)) : wave.z;
	vec4 c = mix(was, now, come);
	vec4 b = texture(body, UV);
	// El campo de debajo tiñe las luces de las casillas.
	if (stain.a > 0.0 && oct(p, -2.0) < 0.0 && (stained.w == 0.0 || stained.w * (stained.z - distance(p, stained.xy)) > 0.0)) {
		float top = max(b.r, max(b.g, b.b)), rest = min(b.r, min(b.g, b.b));
		b.rgb = mix(b.rgb, top * stain.rgb, stain.a * smoothstep(0.52, 0.72, top) * smoothstep(0.10, 0.24, (top - rest) / max(top, 0.01)));
	}
	// Por el cristal, las luces de la ciudad se ven mas que sus tejados.
	float lit = kinds.y < 0.5 ? lamps * step(0.02, b.a) : 0.0;
	c.rgb = b.rgb + (c.rgb + lit * max(c.rgb - vec3(0.46, 0.38, 0.30), 0.0)) * (1.0 - b.a);
	c.a = b.a + c.a * (1.0 - b.a);
	// Lo pintado: en el suelo, en la orilla o, entre los dos, subiendo por la pared.
	float in_ = oct(p, 0.0), out_ = oct(q, 7.0);
	vec2 t = out_ > 0.0 ? q : p;
	if (out_ <= 0.0 && in_ > 0.0) t = mix(p, q, clamp(in_ / max(in_ - out_, 0.001), 0.0, 1.0));
	vec4 over = textureLod(field, (t - vec2(230.0, 0.0)) / vec2(570.0, 600.0), 0.0);
	vec2 side = step(abs(t - vec2(515.0, 300.0)), vec2(285.0, 300.0));
	COLOR = over * side.x * side.y + c * (1.0 - over.a * side.x * side.y);
}
"""

static var _raw := {}              # mesa -> Thread o imagenes ya leidas

var field: Node2D                  # duel_field_visual.gd
var paint := ShaderMaterial.new()   # el de la pantalla; sustituye a DuelCamera.field_material
var _data: Script
var _view := SubViewport.new()
var _skins := []                   # [lo opaco, el cristal]
var _depth := 1.0
var _drawn := []                   # tamaño y clase de suelo con que se hizo la imagen
var _kinds := Vector2(-1, -1)
var _soils := Vector2i(-1, -1)


# --- cuando se usa ------------------------------------------------------------------------------

## Si la mesa elegida se puede ver en 3D con la camara de ahora.
static func wanted(game: String) -> bool:
	var settings := (Engine.get_main_loop() as SceneTree).root.get_node("LauncherSettings")
	return game == "kaiba" and settings.table_depth == "deep" and TABLES.has(settings.field) and DuelCamera.enabled()


## Empieza a leer sus imagenes sin parar nada.
static func request(name: String) -> void:
	if _raw.has(name): return
	var thread := Thread.new()
	if thread.start(_read.bind(name)) == OK: _raw[name] = thread


static func forget() -> void:
	for made: Variant in _raw.values():
		if made is Thread: made.wait_to_finish()
	_raw.clear()


static func _read(name: String) -> Dictionary:
	var files: String = PATH % TABLES[name].FILES
	var out := {}
	for part: String in ["shot", "above", "high", "town"]:
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes("%s_%s.webp" % [files, part])) != OK: return {}
		if part == "high": image.convert(Image.FORMAT_L8)
		else: image.generate_mipmaps()
		out[part] = image
	var state := GLTFState.new()
	var paper := GLTFDocument.new()
	if paper.append_from_buffer(FileAccess.get_file_as_bytes(files + ".glb"), "", state) != OK: return {}
	var tree := paper.generate_scene(state)
	out["mesh"] = (tree.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh   # [lo opaco, el cristal]
	tree.free()
	return out


static func _pieces(name: String) -> Dictionary:
	request(name)
	if _raw.get(name) is Thread: _raw[name] = _raw[name].wait_to_finish()
	return _raw.get(name, {})


## Cuanto se puede hundir el campo sin que la orilla de delante tape las cartas: entero, salvo con camaras bajas.
static func _sinking(data: Script) -> float:
	var h: Basis = DuelCamera.style["to_screen"]
	var up: Vector3 = DuelCamera.style["up"]
	var best := 1.0
	for lip: Vector2 in data.LIPS:
		for x: float in [342.0, 525.0, 708.0]:
			var k := 1.0
			while k > LEAST:
				var q: Vector3 = h * Vector3(x, lip.x, 1.0) + up * lip.y * k
				if q.y / q.z >= DuelCamera.map(h, Vector2(x, CELL_NEAR)).y: break
				k -= 0.02
			best = minf(best, k)
	return maxf(best, LEAST)


# --- montaje ------------------------------------------------------------------------------------

## Viste la mesa que devuelve DuelCamera.tilt_field. Devuelve null, y la deja plana, si falta algo.
static func dress(table: Node, visual: Node2D) -> Node:
	var name: String = (Engine.get_main_loop() as SceneTree).root.get_node("LauncherSettings").field
	var pieces := _pieces(name)
	if pieces.is_empty():
		push_error("No se pudo cargar la mesa en 3D de %s" % name)
		return null
	var made: Node = load("res://scenes/duel/duel_table_kaiba.gd").new()
	made._build(TABLES[name], pieces, table, visual)
	_raw.erase(name)
	return made


func _build(data: Script, pieces: Dictionary, table: Node, visual: Node2D) -> void:
	name = "Table3D"
	_data = data
	field = visual
	_depth = _sinking(data)
	DuelCamera.style["ledge"] = data.LEDGE * _depth
	_frame_piles()
	var h: Basis = DuelCamera.style["to_screen"]
	var up: Vector3 = DuelCamera.style["up"]
	var eye := Basis(h.x, h.y, up).inverse() * -h.z
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.gui_disable_input = true
	_view.positional_shadow_atlas_size = 0
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	var lens := Camera3D.new()
	lens.fov = 90.0
	lens.near = 0.05
	lens.far = 400.0
	_view.add_child(lens)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_CLEAR_COLOR
	_view.add_child(air)
	var values := {"to_screen": h, "up": up, "eye": eye, "deep_": _depth, "low": data.LOW,
		"shot": ImageTexture.create_from_image(pieces["shot"]), "above": ImageTexture.create_from_image(pieces["above"]), "high_": ImageTexture.create_from_image(pieces["high"])}
	for axis in 3:
		values["shot_" + "xyw"[axis]] = Eyes.PHOTO[axis]
		values["above_" + "xyw"[axis]] = Eyes.ABOVE[axis]
	var model := MeshInstance3D.new()
	model.mesh = pieces["mesh"]
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	model.custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
	for part in 2:
		var skin := ShaderMaterial.new()
		skin.shader = Shader.new()
		skin.shader.code = BODY % [["", Relief.COMMON, ""], [", depth_draw_never", Relief.COMMON, "\n\tALPHA = glass;"]][part]
		for key: String in values: skin.set_shader_parameter(key, values[key])
		model.set_surface_override_material(part, skin)
		_skins.append(skin)
	_view.add_child(model)
	paint.shader = Shader.new()
	paint.shader.code = SCREEN.replace("TOWN", "%.1f" % data.TOWN)
	paint.set_shader_parameter("field", (table.get_child(0) as SubViewport).get_texture())
	paint.set_shader_parameter("body", _view.get_texture())
	paint.set_shader_parameter("town", ImageTexture.create_from_image(pieces["town"]))
	paint.set_shader_parameter("to_table", DuelCamera.style["to_table"])
	paint.set_shader_parameter("to_ledge", DuelCamera.plane(data.LEDGE * _depth))
	paint.set_shader_parameter("to_town", DuelCamera.plane(data.TOWN))
	for axis in 3: paint.set_shader_parameter("town_" + "xyw"[axis], Eyes.BELOW[axis])
	paint.set_shader_parameter("haze", data.HAZE)
	paint.set_shader_parameter("lamps", data.LAMPS)
	paint.set_shader_parameter("play", data.PLAY)
	(table.get_node("Screen") as ColorRect).material = paint
	field.drawn(false)
	table.add_child(self)


## Al subir, los montones se acercan a la camara y con la mesa girada alguno se saldria: se estrecha lo justo.
func _frame_piles() -> void:
	var box := Rect2(DuelCamera.project(Vector2(DuelGeometry.DECK[0])), Vector2.ZERO)
	for p in 2:
		for at: Vector2 in [DuelGeometry.DECK[p], DuelGeometry.GRAVE[p], DuelGeometry.location(p, DuelMem.LOC_FUSION)]:
			for corner: Vector2 in [Vector2(-28, -40), Vector2(28, -40), Vector2(-28, 40), Vector2(28, 40)]: box = box.expand(DuelCamera.raised(at + corner, PILE))
	if box.position.x >= ROOM.x and box.end.x <= ROOM.y: return
	var wide := minf(1.0, (ROOM.y - ROOM.x) / box.size.x)
	var left := clampf(box.position.x + box.size.x * (1.0 - wide) / 2.0, ROOM.x, ROOM.y - box.size.x * wide)
	DuelCamera.style.merge(DuelCamera.moved(DuelCamera.style, wide, left - box.position.x * wide), true)


# --- en marcha ----------------------------------------------------------------------------------

## Lo que hay debajo de la mesa con ese terreno: 0 lo suyo, 1 un paisaje en relieve, 2 un suelo dibujado.
func _kind(terrain: int) -> int:
	if terrain <= 0 or terrain >= FieldVisual.NAMES.size(): return 0
	return 1 if FieldVisual.NAMES[terrain] in ModernField.hollow else 2


func _process(_delta: float) -> void:
	if field == null or field.current_terrain < 0: return
	var was: int = field.current_terrain
	var now: int = field.target_terrain
	var kinds := Vector2(_kind(was), _kind(now))
	if kinds != _kinds:
		_kinds = kinds
		paint.set_shader_parameter("kinds", kinds)
	var wave := Vector4(0, 0, 1, 0)
	if was != now:
		wave = field.wave()
		# Como el paisaje en duel_relief_kaiba.gd: pasada la mesa, corre el doble.
		if wave.w > 0.5: wave.z += maxf(wave.z - Vector2(wave.x, wave.y).distance_to(Relief.CENTER) - 150.0, 0.0) * 2.0
		else: wave.z = smoothstep(0.35, 1.0, wave.z / 760.0)
	paint.set_shader_parameter("wave", wave)
	var soils := Vector2i(was if kinds.x > 1.5 else -1, now if kinds.y > 1.5 else -1)
	if soils != _soils:
		_soils = soils
		for side: Array in [["soil_before", soils.x], ["soil", soils.y]]:
			if side[1] >= 0: paint.set_shader_parameter(side[0], ModernField.texture(ModernField.PATH % ["floor", FieldVisual.NAMES[side[1]]]))
	_photograph(maxf(kinds.x, kinds.y) > 0.5)


## La imagen del modelo: se hace al empezar, al cambiar de tamaño la ventana y cuando un campo llega o se va.
func _photograph(open: bool) -> void:
	var screen := get_parent() as Node2D
	var rows := minf(600.0 * absf(get_viewport().get_screen_transform().get_scale().y * screen.get_global_transform_with_canvas().get_scale().y), TALLEST)
	var wide := absf(get_viewport().get_screen_transform().get_scale().x * screen.get_global_transform_with_canvas().get_scale().x) * 570.0
	var size := Vector2i(int(minf(wide, TALLEST * 1.3)), int(rows)).max(Vector2i(285, 300))
	if [size, open] == _drawn: return
	_drawn = [size, open]
	_view.size = size
	for skin: ShaderMaterial in _skins:
		skin.set_shader_parameter("aspect", float(size.x) / size.y)
		skin.set_shader_parameter("bare", open)
		skin.set_shader_parameter("glass", _data.CLEAR if open else _data.GLASS)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE

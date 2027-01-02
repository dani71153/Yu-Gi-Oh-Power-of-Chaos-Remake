class_name DuelCamera
extends Node2D
## Camara inclinada del duelo (no existe en el original; solo Yugi en PC, LauncherSettings.camera).
## El motor, la mesa y la presentacion siguen trabajando en las coordenadas planas de 800x600;
## aqui solo cambia lo que se ve:
## - el fondo del campo se dibuja con perspectiva exacta (shader sobre un SubViewport);
## - cada carta, cifra o efecto del campo se coloca con la transformacion afin que aproxima esa
##   perspectiva en su centro. Se escribe en el RenderingServer justo antes de dibujar, sin tocar
##   las propiedades de los nodos, que la logica y la interpolacion entre ticks vuelven a leer;
## - la mano propia, el panel, los menus y los efectos a pantalla completa siguen planos. La del
##   rival tambien, salvo con la camara "custom": entonces esta de pie tras el borde lejano.
## El puntero hace el camino inverso con unproject().

## `top`: ancho del borde lejano respecto al cercano; `far` y `near`: y en pantalla de ambos.
const STYLES := {
	"master": {"top": 0.80, "far": 61.0, "near": 533.0},
	"links": {"top": 0.66, "far": 75.0, "near": 527.0},
}
## Camara "custom" (camera_editor.gd): inclinacion y giro en grados.
const CUSTOM_TILT := Vector2(0, 50)
const CUSTOM_TURN := Vector2(-15, 15)
const CUSTOM_PRESETS := {
	"above": {"tilt": 0.0, "turn": 0.0}, "soft": {"tilt": 17.0, "turn": 0.0},
	"deep": {"tilt": 27.0, "turn": 0.0}, "low": {"tilt": 44.0, "turn": 0.0},
	"left": {"tilt": 27.0, "turn": -10.0}, "right": {"tilt": 27.0, "turn": 10.0},
}
## Desde esta inclinacion la mano del rival se pone de pie; es vertical en STAND_UPRIGHT.
const STAND_FROM := 10.0
const STAND_UPRIGHT := 44.0
const STAND_Y := 45.0             # linea de la mesa sobre la que se apoya
const LEAN := 56.0                # inclinacion real que se supone a STYLES (duel_forge_kaiba.gd)
const STAND_SCALE := 0.62         # tamaño maximo de sus cartas respecto a HAND_SIZE
const FRAME := Rect2(248.7, 50.0, 548.8, 502.7)
## Marco del tablero en las imagenes fie_*: entre FAR_Y y NEAR_Y, centrado en CENTER_X.
const CENTER_X := 524.5
const FAR_Y := 52.0
const NEAR_Y := 550.0
const FIELD := Rect2(230, 0, 570, 600)
## Entre estas alturas (centro de la pieza) se pasa del campo inclinado a la mano plana.
const OWN_HAND := Vector2(470, 521)
const RIVAL_HAND := Vector2(130, 45)

const FIELD_SHADER := """
shader_type canvas_item;
uniform sampler2D field : filter_linear, repeat_disable;
uniform mat3 to_table;
const vec4 FRAME = vec4(248.7, 50.0, 798.0, 552.7);
float mirror(float v, float lo, float hi) {
	float n = hi - lo;
	float m = mod(v - lo, 2.0 * n);
	return lo + (m < n ? m : 2.0 * n - m);
}
void fragment() {
	vec2 at = vec2(230.0, 0.0) + UV * vec2(570.0, 600.0);
	vec3 h = to_table * vec3(at, 1.0);
	vec2 p = h.xy / max(h.z, 0.0001);
	// Fuera del marco solo hay piedra: se repite en espejo la franja superior de la imagen.
	vec2 past = max(FRAME.xy - p, p - FRAME.zw);
	float outside = max(past.x, past.y);
	float shade = 1.0;
	if (outside > 0.0) {
		p = vec2(mirror(p.x * 0.9, 236.0, 792.0), mirror(p.y * 0.9 + 13.0, 2.0, 46.0));
		shade = 0.55 + 0.35 * clamp(outside / 40.0, 0.0, 1.0);
	}
	COLOR = vec4(textureLod(field, (p - vec2(230.0, 0.0)) / vec2(570.0, 600.0), 0.0).rgb * shade, 1.0);
}
"""
## La linea final de FIELD_SHADER y la que la sustituye con la mesa hueca: fuera del tablero, lo que
## no es del todo opaco (los adornos del marco) tampoco se dibuja. Lo de fuera es una tira repetida:
## mientras llega un campo, la onda (`front`) retira la de la mesa de antes (`before`). `stain` tiñe las luces que
## el marco lleva en el cristal de las casillas, desde donde diga `stained` (como `front` en duel_relief_kaiba.gd).
const SOLID := "	COLOR = vec4(textureLod(field, (p - vec2(230.0, 0.0)) / vec2(570.0, 600.0), 0.0).rgb * shade, 1.0);\n"
const HOLLOW := """	vec4 drawn = textureLod(field, (p - vec2(230.0, 0.0)) / vec2(570.0, 600.0), 0.0);
	vec2 side = abs(h.xy / max(h.z, 0.0001) - vec2(524.5, 301.5));
	float away = max(max(side.x - 272.0, side.y - 249.0), (side.x + side.y - 480.0) * 0.707);
	if (stain.a > 0.0 && (stained.w == 0.0 || stained.w * (stained.z - distance(h.xy / max(h.z, 0.0001), stained.xy)) > 0.0))
		drawn.rgb = mix(drawn.rgb, max(drawn.r, max(drawn.g, drawn.b)) * stain.rgb, stain.a * smoothstep(0.97, 0.90, drawn.a));
	COLOR = vec4(drawn.rgb * shade, drawn.a) * mix(1.0, smoothstep(0.86, 0.98, drawn.a), smoothstep(-1.0, 1.0, away));
	if (outside > 0.0 && front.w > 0.0) {
		vec3 old = textureLod(before, (p - vec2(230.0, 0.0)) / vec2(570.0, 600.0), 0.0).rgb * shade;
		COLOR = vec4(old, 1.0) * smoothstep(0.0, 14.0, distance(h.xy / max(h.z, 0.0001), front.xy) - front.z);
	}
"""

## Sombra de la mano del rival de pie: la union de todas sus cartas, para que no se oscurezca mas
## donde se solapan. Cada carta: centro y semilados en pantalla, y la inversa de sus ejes.
const SHADOW_CARDS := 16
const SHADOW_OFFSET := Vector2(8, 8)
const SHADOW_SHADER := """
shader_type canvas_item;
uniform int count = 0;
uniform vec4 boxes[16];
uniform vec4 axes[16];
varying vec2 at;
void vertex() { at = VERTEX; }
void fragment() {
	float near = 1000.0;
	for (int i = 0; i < count; i++) {
		vec2 d = at - boxes[i].xy;
		vec2 q = abs(vec2(dot(axes[i].xy, d), dot(axes[i].zw, d))) - boxes[i].zw;
		near = min(near, length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0));
	}
	COLOR = vec4(0.0, 0.0, 0.0, 0.6 * (1.0 - smoothstep(-5.0, 9.0, near)));
}
"""

## Carta tumbada con la perspectiva exacta de la mesa: la transformacion afin la deja igual de ancha
## por los dos lados y parece levantada. `bend`: centro de la pieza y cuanto se aleja la mesa desde el
## (parte de la distancia por unidad), en los ejes de la pieza. Solo si la camara lleva "exact".
const CARD_SHADER := """
shader_type canvas_item;
instance uniform vec4 bend;
varying vec3 at;
varying vec4 tint;
void vertex() {
	float away = 1.0 + dot(bend.zw, VERTEX - bend.xy);
	at = vec3(UV, 1.0) / away;
	VERTEX = bend.xy + (VERTEX - bend.xy) / away;
	tint = COLOR;
}
void fragment() {
	vec2 uv = at.xy / at.z;
	vec2 rim = min(uv, 1.0 - uv) / max(fwidth(uv), vec2(0.00001));   // pixeles hasta el borde: sin escalones
	COLOR = texture(TEXTURE, uv) * tint;
	COLOR.a *= clamp(min(rim.x, rim.y), 0.0, 1.0);
}
"""

## Camara activa o vacia (mesa plana). La fija cada pantalla de duelo con fixed() o custom():
## `to_screen` y `to_table` son homografias sobre (x, y, 1); `stand`, si existe, lleva a pantalla
## el plano vertical de la mano del rival, (x de la mesa, altura, 1), y `from_stand` es su inversa.
## `shadow`: esa mano proyecta sombra. `up` es lo que suma a `to_screen` cada unidad de altura.
## `ledge`, con las mesas en 3D de Kaiba (duel_table_kaiba.gd): altura de las orillas de los lados, donde
## estan los montones; lo que va hacia ellos sube por la pared (`lift`).
static var style: Dictionary = {}
## Desde el centro de la mesa: donde empieza y acaba esa pared para un punto, y para una carta entera.
const WALL := Vector2(191, 205)
const WALL_CARD := Vector2(160, 222)
const WALL_BODY := Vector2(200, 207)   # las maquinas de al lado de una casilla se quedan en el suelo

## Contenedores cuyos hijos se proyectan salvo los marcados con la meta "flat".
var board: Node2D
var visual: Node2D
var phase_bar: Node2D
var hands: Node2D
var _shadow: Node2D
var _card_material: ShaderMaterial


static func enabled() -> bool:
	return not style.is_empty()


## Camara de STYLES, o vacia si no existe ("original").
static func fixed(key: String) -> Dictionary:
	if key not in STYLES: return {}
	var top: float = STYLES[key]["top"]
	var far: float = STYLES[key]["far"]
	var near: float = STYLES[key]["near"]
	var depth := NEAR_Y - FAR_Y
	# w = a + b*y crece hacia el borde lejano; x' = centro + (x - centro) / w.
	var b := (1.0 - 1.0 / top) / depth
	var a := 1.0 / top - b * FAR_Y
	var slope := (near - far) / depth
	var to_screen := Basis(Vector3(1, 0, 0), Vector3(CENTER_X * b, slope + far * b, b),
		Vector3(CENTER_X * (a - 1.0), far * a - slope * FAR_Y, a))
	return {"to_screen": to_screen, "to_table": to_screen.inverse(), "up": _upright(to_screen)}


## La altura sobre la mesa que corresponde a una homografia, si la camara se inclina LEAN grados.
static func _upright(h: Basis) -> Vector3:
	var slope := Vector2(h.x.z, h.y.z)
	var r := slope.length()
	var size := r / sin(deg_to_rad(LEAN))
	var one := Vector2(h.x.x, h.x.y)
	var two := Vector2(h.y.x, h.y.y)
	var across := one * slope.y - two * slope.x
	var focal := across.length() / (r * size)
	var away := across.orthogonal().normalized()
	if away.y > 0.0: away = -away
	var middle := (one * slope.x + two * slope.y) / (r * r) - away * focal / tan(deg_to_rad(LEAN))
	var seen := func(c: Vector3) -> Vector3: return Vector3((c.x - middle.x * c.z) / focal, -(c.y - middle.y * c.z) / focal, -c.z) / size
	var up: Vector3 = (seen.call(h.y) as Vector3).cross(seen.call(h.x)) * size
	return Vector3(up.x * focal - middle.x * up.z, -up.y * focal - middle.y * up.z, -up.z)


## Camara con la inclinacion y el giro dados, encajada en el hueco del campo.
static func custom(tilt: float, turn: float, shadow := true) -> Dictionary:
	tilt = clampf(tilt, CUSTOM_TILT.x, CUSTOM_TILT.y)
	turn = clampf(turn, CUSTOM_TURN.x, CUSTOM_TURN.y)
	var ct := cos(deg_to_rad(tilt))
	var st := sin(deg_to_rad(tilt))
	var cp := cos(deg_to_rad(turn))
	var sp := sin(deg_to_rad(turn))
	# Cuanto mas baja la camara, mas lejos esta: si no, el campo del rival quedaria diminuto.
	var focal := 560.0 + 130.0 * maxf(0.0, (tilt - 27.0) / 17.0)
	var middle := FRAME.get_center()
	# Un punto (x, y, altura) de la mesa visto por la camara, antes de encajarlo.
	var see := func(x: float, y: float, up: float, one: float) -> Vector3:
		var dx := cp * (x - middle.x * one) - sp * (y - middle.y * one)
		var dy := sp * (x - middle.x * one) + cp * (y - middle.y * one)
		return Vector3(focal * dx, focal * (ct * dy - st * up), focal * one - st * dy - ct * up)
	var table := Basis(see.call(1.0, 0.0, 0.0, 0.0), see.call(0.0, 1.0, 0.0, 0.0), see.call(0.0, 0.0, 0.0, 1.0))
	var rise := PI / 2.0 * minf(1.0, tilt / STAND_UPRIGHT)
	var stand := Basis(table.x, see.call(0.0, -cos(rise), sin(rise), 0.0), see.call(0.0, STAND_Y, 0.0, 1.0))
	var box := Rect2(map(table, FRAME.position), Vector2.ZERO)
	for corner in [Vector2(FRAME.end.x, FRAME.position.y), FRAME.end, Vector2(FRAME.position.x, FRAME.end.y)]:
		box = box.expand(map(table, corner))
	# La mesa vista desde arriba se queda donde esta; al inclinarla deja sitio a las dos manos.
	var ease := smoothstep(0.0, STAND_FROM, maxf(tilt, absf(turn)))
	var room := lerpf(FRAME.size.y, 478.0, ease)
	var top := box.position.y
	if tilt >= STAND_FROM:
		room = 526.0
		for x in [-145.0, 145.0]:
			top = minf(top, map(stand, Vector2(middle.x + x, DuelGeometry.HAND_SIZE.y * STAND_SCALE + 5.0)).y)
	var sx := minf(lerpf(FRAME.size.x, 562.0, ease) / box.size.x, 1.15)
	var sy := minf(sx * 1.22, room / (box.end.y - top))
	sx = minf(sx, sy * 1.15)
	var fit := Basis(Vector3(sx, 0, 0), Vector3(0, sy, 0), Vector3(
		lerpf(middle.x, 515.0, ease) - sx * box.get_center().x, lerpf(FRAME.end.y, 532.0, ease) - sy * box.end.y, 1))
	var result := {"to_screen": fit * table, "up": fit * see.call(0.0, 0.0, 1.0, 0.0)}
	result["to_table"] = result["to_screen"].inverse()
	if tilt >= STAND_FROM:
		result["stand"] = fit * stand
		result["from_stand"] = result["stand"].inverse()
		result["shadow"] = shadow
	return result


## La misma camara con la mesa a `wide` de su ancho; su altura no cambia.
static func narrowed(layout: Dictionary, wide: float) -> Dictionary:
	return moved(layout, wide, CENTER_X * (1.0 - wide))


## Lo mismo, llevada ademas a `right`: x de la pantalla -> x * wide + right.
static func moved(layout: Dictionary, wide: float, right: float) -> Dictionary:
	var squeeze := Basis(Vector3(wide, 0, 0), Vector3(0, 1, 0), Vector3(right, 0, 1))
	var result := layout.duplicate()
	result["to_screen"] = squeeze * layout["to_screen"]
	result["to_table"] = result["to_screen"].inverse()
	result["up"] = squeeze * layout["up"]
	if layout.has("stand"):
		result["stand"] = squeeze * layout["stand"]
		result["from_stand"] = result["stand"].inverse()
	return result


static func map(matrix: Basis, p: Vector2) -> Vector2:
	var h := matrix * Vector3(p.x, p.y, 1.0)
	return Vector2(h.x, h.y) / (h.z if absf(h.z) > 1e-9 else 1e-9)


## Altura de la mesa en `p`: cero, salvo en las orillas de una mesa hundida.
static func lift(p: Vector2, wall := WALL) -> float:
	var high: float = style.get("ledge", 0.0)
	return high * smoothstep(wall.x, wall.y, absf(p.x - CENTER_X)) if high > 0.0 else 0.0


## Pantalla -> el plano que esta a esa altura sobre la mesa.
static func plane(height: float) -> Basis:
	var h: Basis = style["to_screen"]
	return Basis(h.x, h.y, h.z + style["up"] * height).inverse()


## Mesa plana -> pantalla.
static func project(p: Vector2) -> Vector2:
	if style.is_empty(): return p
	return _at_height(p, lift(p)) if style.has("ledge") else map(style["to_screen"], p)


## Lo mismo para un punto a `height` sobre la mesa.
static func raised(p: Vector2, height: float) -> Vector2:
	return p if style.is_empty() else _at_height(p, height + lift(p))


static func _at_height(p: Vector2, height: float) -> Vector2:
	var h: Vector3 = style["to_screen"] * Vector3(p.x, p.y, 1.0) + style["up"] * height
	return Vector2(h.x, h.y) / h.z


## Pantalla -> mesa plana.
static func unproject(p: Vector2) -> Vector2:
	if style.is_empty(): return p
	var flat := map(style["to_table"], p)
	if not style.has("ledge"): return flat
	# Primero lo que esta mas alto: la orilla tapa lo de detras. Entre ella y el suelo, la pared.
	var high := map(plane(style["ledge"]), p)
	var out := absf(high.x - CENTER_X)
	var into := absf(flat.x - CENTER_X)
	if out >= WALL.y: return high
	if into <= WALL.x: return flat
	return flat.lerp(high, clampf((into - WALL.x) / maxf(into - WALL.x + WALL.y - out, 0.001), 0.0, 1.0))


# --- mano del rival de pie --------------------------------------------------------------------
# Para la logica sigue plana arriba de la pantalla. Aqui la x se conserva y lo que una carta baja
# hacia la mesa pasa a ser altura, de modo que el abanico queda derecho y la senalada sube.

static func standing() -> bool:
	return style.has("stand")


## [escala, altura del centro cuando y = 0] de la mano del rival en su plano.
static func _stand_layout() -> Array:
	var size := 1.0
	var rest := 0.0
	var drop := 0.0
	if not DuelGeometry.hand_style.is_empty():
		var side: Dictionary = DuelGeometry.hand_style[1]
		size = side["scale"]
		rest = side["y"]
		drop = float(side["span"]) / 2.0 * tan(deg_to_rad(float(side["tilt"])) / 2.0)
	var k := minf(1.0, STAND_SCALE / size)
	return [k, (DuelGeometry.HAND_SIZE.y * size / 2.0 + drop - rest) * k + 2.0]


static func _stand_point(p: Vector2) -> Vector2:
	var layout := _stand_layout()
	return Vector2(CENTER_X + (p.x - DuelGeometry.HAND_CENTER_X) * layout[0], layout[1] + p.y * layout[0])


## Punto de la mano plana del rival -> pantalla, y al reves.
static func project_rival_hand(p: Vector2) -> Vector2:
	return map(style["stand"], _stand_point(p)) if standing() else p


static func unproject_rival_hand(p: Vector2) -> Vector2:
	if not standing(): return p
	var layout := _stand_layout()
	var at := map(style["from_stand"], p)
	return Vector2(DuelGeometry.HAND_CENTER_X + (at.x - CENTER_X) / layout[0], (at.y - layout[1]) / layout[0])


## [x, y, posicion, giro] con que se dibuja una pieza de la mano del rival centrada en `center`.
static func _stand_pose(center: Vector2) -> Array:
	var matrix: Basis = style["stand"]
	var at := _stand_point(center)
	var k: float = _stand_layout()[0]
	var x := (map(matrix, at + Vector2(1, 0)) - map(matrix, at - Vector2(1, 0))) / 2.0 * k
	var y := (map(matrix, at - Vector2(0, 1)) - map(matrix, at + Vector2(0, 1))) / 2.0 * k
	# En la mano plana van cabeza abajo y abiertas hacia la mesa: de pie, derechas y hacia arriba.
	var fan := float(DuelGeometry.hand_pose(center)[1]) * clampf((88.0 - center.y) / 38.0, 0.0, 1.0)
	return [x, y, map(matrix, at), -PI - 2.0 * fan]


## Cuanto se inclina una pieza con centro en `p`: 1 en el campo, 0 en las manos.
static func _weight(p: Vector2) -> float:
	if p.y > 300.0: return 1.0 - smoothstep(OWN_HAND.x, OWN_HAND.y, p.y)
	return 1.0 - smoothstep(0.0, 1.0, (RIVAL_HAND.x - p.y) / (RIVAL_HAND.x - RIVAL_HAND.y))


## Transformacion afin que lleva a pantalla lo dibujado alrededor de `center`.
## `on_table`: la pieza pertenece a la mesa aunque este a la altura de la mano (contadores).
static func affine_at(center: Vector2, on_table := false) -> Transform2D:
	if style.is_empty(): return Transform2D.IDENTITY
	var weight := 1.0 if on_table else _weight(center)
	var upright := weight < 1.0 and center.y < 300.0 and center.x >= FIELD.position.x and standing()
	if weight <= 0.0 and not upright: return Transform2D.IDENTITY
	var high := lift(center, WALL_CARD)
	var x := (_at_height(center + Vector2(1, 0), high) - _at_height(center - Vector2(1, 0), high)) / 2.0
	var y := (_at_height(center + Vector2(0, 1), high) - _at_height(center - Vector2(0, 1), high)) / 2.0
	var at := _at_height(center, high)
	if upright:
		var pose := _stand_pose(center)
		x = (pose[0] as Vector2).lerp(x, weight)
		y = (pose[1] as Vector2).lerp(y, weight)
		at = (pose[2] as Vector2).lerp(at, weight)
		return Transform2D(x, y, at) * Transform2D(float(pose[3]) * (1.0 - weight), Vector2.ZERO).translated_local(-center)
	if weight < 1.0:
		x = Vector2.RIGHT.lerp(x, weight)
		y = Vector2.DOWN.lerp(y, weight)
		at = center.lerp(at, weight)
	return Transform2D(x, y, at - x * center.x - y * center.y)


## Fondo del campo en perspectiva. `field` (duel_field_visual.gd) pasa a dibujarse en un
## SubViewport propio y el resultado ocupa su sitio. `hollow`: por sus huecos se ve lo de detras
## (duel_relief_kaiba.gd).
static func tilt_field(field: Node2D, hollow := false) -> Node:
	var root := Node2D.new()
	var viewport := SubViewport.new()
	# Los campos modernos tienen el triple de detalle que los originales.
	viewport.size = Vector2i(FIELD.size) * (2 if Engine.get_main_loop().root.get_node("LauncherSettings").field == "original" else 3)
	viewport.size_2d_override = Vector2i(FIELD.size)
	viewport.size_2d_override_stretch = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input = true
	viewport.transparent_bg = hollow
	root.add_child(viewport)
	field.position = Vector2.ZERO
	viewport.add_child(field)
	var screen := ColorRect.new()
	screen.name = "Screen"
	screen.position = FIELD.position
	screen.size = FIELD.size
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.material = field_material(viewport.get_texture(), style, hollow)
	root.add_child(screen)
	return root


static func field_material(field: Texture2D, camera: Dictionary, hollow := false) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = FIELD_SHADER.replace(SOLID, HOLLOW).replace("canvas_item;", "canvas_item;\nrender_mode blend_premul_alpha;\nuniform vec4 front = vec4(0.0);\nuniform vec4 stain = vec4(0.0);\nuniform vec4 stained = vec4(0.0);\nuniform sampler2D before : filter_linear;") if hollow else FIELD_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("field", field)
	material.set_shader_parameter("to_table", camera["to_table"])
	return material


func _ready() -> void:
	_add_shadow.call_deferred()   # cuando la mano ya tiene su sitio en la escena


## La sombra se dibuja justo debajo de las cartas de la mano.
func _add_shadow() -> void:
	var cards := hands if is_instance_valid(hands) else board
	if not is_instance_valid(cards) or not cards.is_inside_tree(): return
	var shader := Shader.new()
	shader.code = SHADOW_SHADER
	var paint := ShaderMaterial.new()
	paint.shader = shader
	_shadow = Node2D.new()
	_shadow.material = paint
	_shadow.transform = cards.transform
	_shadow.draw.connect(func() -> void: _shadow.draw_rect(Rect2(FIELD.position, Vector2(FIELD.size.x, 300)), Color.WHITE))
	cards.get_parent().add_child(_shadow)
	cards.get_parent().move_child(_shadow, cards.get_index())


func _cast_shadow() -> void:
	if not is_instance_valid(_shadow): return
	var boxes := PackedVector4Array()
	var axes := PackedVector4Array()
	if style.get("shadow", false):
		for sprite: Node in (hands if is_instance_valid(hands) else board).get_children():
			if sprite is not Sprite2D or not sprite.has_meta("rival_hand") or boxes.size() == SHADOW_CARDS: continue
			var local: Transform2D = sprite.transform
			var rect: Rect2 = sprite.get_rect()
			var shown := affine_at(local * rect.get_center()) * local
			var center := shown * rect.get_center() + SHADOW_OFFSET
			var across := shown.x.length()
			var along := shown.y.length()
			var inverse := Transform2D(shown.x / across, shown.y / along, Vector2.ZERO).affine_inverse()
			boxes.append(Vector4(center.x, center.y, rect.size.x / 2.0 * across, rect.size.y / 2.0 * along))
			axes.append(Vector4(inverse.x.x, inverse.y.x, inverse.x.y, inverse.y.y))
	var paint: ShaderMaterial = _shadow.material
	paint.set_shader_parameter("count", boxes.size())
	if boxes.is_empty(): return
	boxes.resize(SHADOW_CARDS)
	axes.resize(SHADOW_CARDS)
	paint.set_shader_parameter("boxes", boxes)
	paint.set_shader_parameter("axes", axes)


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_apply)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_apply)


func _apply() -> void:
	if style.is_empty(): return
	if is_instance_valid(board):
		for node in board.get_children():
			if not node.has_meta("flat"): _tilt(node, not node.has_meta("rival_hand"))
	if is_instance_valid(hands):
		for node in hands.get_children():
			if node.has_meta("rival_hand"): _tilt(node, false)
	_cast_shadow()
	if is_instance_valid(visual):
		for node in visual.get_children():
			if not node.has_meta("flat"): _tilt(node, false)
	if is_instance_valid(phase_bar):
		RenderingServer.canvas_item_set_transform(phase_bar.get_canvas_item(), affine_at(phase_bar.CENTER) * phase_bar.transform)


func _tilt(node: Node, on_table: bool) -> void:
	if node is not Node2D: return
	var item := node as Node2D
	var local := item.transform
	var center: Vector2
	if item is Sprite2D:
		center = local * (item as Sprite2D).get_rect().get_center()
	elif item.has_meta("center"):
		center = item.get_meta("center")
	elif item is Polygon2D:
		center = local.origin
	else:
		return
	RenderingServer.canvas_item_set_transform(item.get_canvas_item(), affine_at(center, on_table) * local)
	if style.get("exact", false) and item is Sprite2D and item.material == null: _bend(item, center, 1.0 if on_table else _weight(center))


## Lo que le falta a la transformacion afin para ser la perspectiva de la mesa.
func _bend(sprite: Sprite2D, center: Vector2, weight: float) -> void:
	if _card_material == null:
		_card_material = ShaderMaterial.new()
		_card_material.shader = Shader.new()
		_card_material.shader.code = CARD_SHADER
	var matrix: Basis = style["to_screen"]
	var place: Vector3 = matrix * Vector3(center.x, center.y, 1.0) + style["up"] * lift(center, WALL_CARD)
	var away := Vector2(matrix.x.z, matrix.y.z) / place.z * weight
	var middle := sprite.get_rect().get_center()
	var item := sprite.get_canvas_item()
	RenderingServer.canvas_item_set_material(item, _card_material.get_rid())
	RenderingServer.canvas_item_set_instance_shader_parameter(item, "bend", Vector4(middle.x, middle.y, away.dot(sprite.transform.x), away.dot(sprite.transform.y)))

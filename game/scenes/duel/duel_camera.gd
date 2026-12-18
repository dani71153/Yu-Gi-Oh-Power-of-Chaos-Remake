class_name DuelCamera
extends Node2D
## Camara inclinada del duelo (no existe en el original; solo Yugi en PC, LauncherSettings.camera).
## El motor, la mesa y la presentacion siguen trabajando en las coordenadas planas de 800x600;
## aqui solo cambia lo que se ve:
## - el fondo del campo se dibuja con perspectiva exacta (shader sobre un SubViewport);
## - cada carta, cifra o efecto del campo se coloca con la transformacion afin que aproxima esa
##   perspectiva en su centro. Se escribe en el RenderingServer justo antes de dibujar, sin tocar
##   las propiedades de los nodos, que la logica y la interpolacion entre ticks vuelven a leer;
## - la mano, el panel, los menus y los efectos a pantalla completa siguen planos.
## El puntero hace el camino inverso con unproject().

## `top`: ancho del borde lejano respecto al cercano; `far` y `near`: y en pantalla de ambos.
const STYLES := {
	"master": {"top": 0.80, "far": 61.0, "near": 533.0},
	"links": {"top": 0.66, "far": 75.0, "near": 527.0},
}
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
uniform float top;
uniform float far_y;
uniform float near_y;
const vec4 FRAME = vec4(248.7, 50.0, 798.0, 552.7);
float mirror(float v, float lo, float hi) {
	float n = hi - lo;
	float m = mod(v - lo, 2.0 * n);
	return lo + (m < n ? m : 2.0 * n - m);
}
void fragment() {
	vec2 at = vec2(230.0, 0.0) + UV * vec2(570.0, 600.0);
	float a = 1.0 / top;
	float q = (at.y - far_y) / (near_y - far_y);
	float t = a * q / max(1.0 - (1.0 - a) * q, 0.0001);
	vec2 p = vec2(524.5 + (at.x - 524.5) * (a + (1.0 - a) * t), 52.0 + t * 498.0);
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

## Estilo activo o vacio (mesa plana). Lo fija cada pantalla de duelo.
static var style: Dictionary = {}

## Contenedores cuyos hijos se proyectan salvo los marcados con la meta "flat".
var board: Node2D
var visual: Node2D
var phase_bar: Node2D


static func enabled() -> bool:
	return not style.is_empty()


## Anchura inversa de la fila `t` (0 = borde lejano, 1 = cercano).
static func _depth(t: float) -> float:
	var a := 1.0 / float(style["top"])
	return a + (1.0 - a) * t


## Mesa plana -> pantalla.
static func project(p: Vector2) -> Vector2:
	if style.is_empty(): return p
	var t := (p.y - FAR_Y) / (NEAR_Y - FAR_Y)
	var w := _depth(t)
	return Vector2(CENTER_X + (p.x - CENTER_X) / w, lerpf(style["far"], style["near"], t / w))


## Pantalla -> mesa plana.
static func unproject(p: Vector2) -> Vector2:
	if style.is_empty(): return p
	var a := 1.0 / float(style["top"])
	var q := (p.y - float(style["far"])) / (float(style["near"]) - float(style["far"]))
	var t := a * q / maxf(1.0 - (1.0 - a) * q, 0.0001)
	return Vector2(CENTER_X + (p.x - CENTER_X) * _depth(t), lerpf(FAR_Y, NEAR_Y, t))


## Cuanto se inclina una pieza con centro en `p`: 1 en el campo, 0 en las manos.
static func _weight(p: Vector2) -> float:
	if p.y > 300.0: return 1.0 - smoothstep(OWN_HAND.x, OWN_HAND.y, p.y)
	return 1.0 - smoothstep(0.0, 1.0, (RIVAL_HAND.x - p.y) / (RIVAL_HAND.x - RIVAL_HAND.y))


## Transformacion afin que lleva a pantalla lo dibujado alrededor de `center`.
## `on_table`: la pieza pertenece a la mesa aunque este a la altura de la mano (contadores).
static func affine_at(center: Vector2, on_table := false) -> Transform2D:
	if style.is_empty(): return Transform2D.IDENTITY
	var weight := 1.0 if on_table else _weight(center)
	if weight <= 0.0: return Transform2D.IDENTITY
	var x := (project(center + Vector2(1, 0)) - project(center - Vector2(1, 0))) / 2.0
	var y := (project(center + Vector2(0, 1)) - project(center - Vector2(0, 1))) / 2.0
	var at := project(center)
	if weight < 1.0:
		x = Vector2.RIGHT.lerp(x, weight)
		y = Vector2.DOWN.lerp(y, weight)
		at = center.lerp(at, weight)
	return Transform2D(x, y, at - x * center.x - y * center.y)


## Fondo del campo en perspectiva. `field` (duel_field_visual.gd) pasa a dibujarse en un
## SubViewport propio y el resultado ocupa su sitio.
static func tilt_field(field: Node2D) -> Node:
	var root := Node2D.new()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(FIELD.size) * 2
	viewport.size_2d_override = Vector2i(FIELD.size)
	viewport.size_2d_override_stretch = true
	viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.gui_disable_input = true
	root.add_child(viewport)
	field.position = Vector2.ZERO
	viewport.add_child(field)
	var screen := ColorRect.new()
	screen.position = FIELD.position
	screen.size = FIELD.size
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = FIELD_SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("field", viewport.get_texture())
	material.set_shader_parameter("top", style["top"])
	material.set_shader_parameter("far_y", style["far"])
	material.set_shader_parameter("near_y", style["near"])
	screen.material = material
	root.add_child(screen)
	return root


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_apply)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_apply)


func _apply() -> void:
	if style.is_empty(): return
	if is_instance_valid(board):
		for node in board.get_children():
			if not node.has_meta("flat"): _tilt(node, true)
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

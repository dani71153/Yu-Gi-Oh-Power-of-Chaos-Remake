extends Node2D
## Lo que un campo con relieve hace con las cartas (Pen de Kaiba, K51; LauncherSettings.land_life): rodea al
## monstruo que gana fuerza, responde a los golpes, llena la casilla que se queda vacia y las grietas, y
## acusa la caida de un monstruo pesado. Solo se ve: el duelo nunca lo espera.
##
## La carta es siempre del ataque o del efecto que este en marcha; el campo solo tiene el suelo. Por eso va
## encima de la mesa y debajo de las cartas, y responde cuando la casilla ya esta vacia.
##
## Lo que hace cada campo esta en su archivo, en lands_kaiba/ (ver land.gd): `blow`, `thud`, `fill`, `dress` y
## `rug`. Lo que se mueve fuera de la mesa lo dibuja duel_relief_kaiba.gd con los golpes que se apuntan aqui
## (`_blows`, `surge`).

const Relief := preload("res://scenes/duel/duel_relief_kaiba.gd")
const FieldVisual := preload("res://scenes/duel/duel_field_visual.gd")
const HEAVY := 0.42                # peso (duel_slam.gd) desde el que un monstruo es pesado
const AFTER_BLOW := 0.45           # tras un ataque, lo que se espera para llenar la casilla: los trozos ya van de camino
const PATIENCE := 6.0              # y tras un efecto, como mucho, aunque no acabe
const BLOW := 2.4                  # segundos que dura la onda de un golpe
const RUG := Vector2(132, 152)     # el trozo de suelo de cada casilla

## Godot pasa el color a la pantalla despues de multiplicarlo por su opacidad, y los bordes saldrian con
## halo: `inked` lo deja ya contado.
## `laid` es la cuenta exacta, para lo que va a medias y en muchas capas (polvo, nieve, granos): este lienzo enseña
## los numeros tal cual y solo se come los muy oscuros. Con `inked` eso se apaga; no se cambia porque los bordes y
## las luces de las casillas estan ajustados con ella. `c`, en luz lineal, como llega un color de un ajuste.
const INK := """
vec3 laid(vec3 c, float a) {
	c = mix(c * 12.92, 1.055 * pow(max(c, 0.0), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)) * a;
	return c + 0.024 * exp(-c * 14.0) * smoothstep(0.0, 0.004, c);
}
vec3 inked(vec3 c, float a) {
	float u = max(max(a, max(c.r, max(c.g, c.b))), 0.0001);
	c = clamp(c / u, 0.0, 1.0);
	c = mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c)) * min(u, 1.0);
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}
"""
## El suelo de una casilla: `rug_high` lo levanta y `rug` lo pinta (color ya multiplicado por su opacidad).
## `q`, desde el centro de la casilla; `shown`, cuanto favorece a su carta (-1 a 1); `gap`, segundos vacia.
const RUGS := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform vec2 at;
uniform vec2 half_ = vec2(25.0, 36.0);
uniform vec2 mid;                      // centro del hueco de la casilla, desde la carta
uniform vec4 hole = vec4(32.0, 43.0, 2.0, 0.0);   // medio ancho, medio alto, esquina redonda y cortada
uniform float cut = 0.0;               // las otras dos esquinas
uniform float hexed = 0.0;             // en hexagonos, como el relieve
uniform float shown = 0.0;
uniform float gap = -1.0;
uniform float lifted = 0.0;
const vec3 SUN = vec3(-0.567, -0.547, 0.616);
varying vec2 q;
float box(vec2 p, vec2 b, float r) { vec2 d = abs(p) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
float cell(vec2 p) {                   // negativo dentro del hueco
	p -= mid;
	float d = box(p, hole.xy, hole.z), far_ = hole.x + hole.y;
	return max(d, max(abs(p.x + p.y) - far_ + hole.w, abs(p.x - p.y) - far_ + cut) * 0.7071);
}
float bell(float x, float a, float b, float c) { return smoothstep(a, b, x) * (1.0 - smoothstep(b, c, x)); }
vec4 over(vec4 low, vec3 color, float a) { a = clamp(a, 0.0, 1.0); return vec4(color * a, a) + low * (1.0 - a); }
// Ruido que gira alrededor de `o` = 0, mas deprisa cuanto mas dentro: dos copias que se turnan para no retorcerse.
vec2 wound(vec2 o, float turn, float s) { float a = turn * s * 34.0 / (length(o) + 16.0); return mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * o; }
float swirl(vec2 o, float turn, float fine) {
	float s = fract(t * 0.4), s2 = fract(t * 0.4 + 0.5);
	return mix(n(wound(o, turn, s) * fine + at), n(wound(o, turn, s2) * fine + at + 91.0), abs(s * 2.0 - 1.0));
}
%s
void vertex() {
	q = VERTEX.xy;
	VERTEX = seen(vec3(at + q, rug_high(q) + 0.6)).xyz;
}
void fragment() {
	vec2 p = q;
	float bevel = 1.0;
	if (hexed > 0.0) {
		vec2 s = vec2(1.0, 1.7320508) * 6.5, a = mod(at + q, s) - s * 0.5, b = mod(at + q - s * 0.5, s) - s * 0.5;
		vec2 o = dot(a, a) < dot(b, b) ? a : b;
		p = q - o;
		vec2 e = abs(o);
		float side = 3.25 - max(e.x, e.x * 0.5 + e.y * 0.8660254);
		bevel = smoothstep(0.05, 0.35, side) * (1.0 + 0.55 * smoothstep(0.9, 0.3, side) * dot(o / max(length(o), 0.01), vec2(-0.72, -0.69)));
	}
	vec4 c = rug(p);
	c.rgb *= bevel;
	float end_ = smoothstep(0.0, 8.0, min(66.0 - abs(q.x), 76.0 - abs(q.y)));
	ALBEDO = inked(c.rgb * end_, c.a * end_);
	ALPHA = c.a * end_;
}
"""

## Todo lo que salta por el aire sigue la misma cuenta: sale de `from`, frena con `drag` y cae con `fall`.
const FLIGHT := """
uniform vec3 from;
uniform vec2 area = vec2(0.0);
uniform float age = 0.0;
uniform float life = 1.0;
uniform vec2 out_ = vec2(10.0, 40.0);  // lo que se aleja por segundo, de menos a mas
uniform vec2 rise = vec2(40.0, 120.0);
uniform float fall = 240.0;
uniform float drag = 0.0;
uniform vec3 wind = vec3(0.0);
uniform float spread = 0.05;           // cuanto tardan en salir todas
uniform float toward = 0.0;
uniform float fan = 6.2832;
uniform float size = 1.4;
uniform vec2 rim = vec2(0.0);          // salen del borde de ese rectangulo
uniform float loop = 0.0;              // vuelven a salir cada tantos segundos
uniform float power = 1.0;
uniform vec3 one : source_color;
uniform vec3 two : source_color;
float flown(vec4 s, out vec3 p, out vec3 v, out vec4 s2) {
	s2 = fract(s * vec4(17.31, 31.73, 7.17, 13.91) + s.yzwx * 5.3);
	float go = loop > 0.0 ? fract(t / loop + s.w) * loop : age - s.w * spread;
	if (loop > 0.0) s2 = fract(s2 + floor(t / loop + s.w) * vec4(0.37, 0.71, 0.13, 0.59));
	float turn = toward + (s.x - 0.5) * fan;
	vec3 push_ = vec3(vec2(cos(turn), sin(turn)) * mix(out_.x, out_.y, s.y), mix(rise.x, rise.y, s.z));
	float slow = drag > 0.0 ? (1.0 - exp(-drag * go)) / drag : go;
	vec2 start = (s2.xy - 0.5) * area;
	if (rim.x > 0.0) {
		float k = s2.x * 4.0, f = fract(k) * 2.0 - 1.0;
		start = k < 2.0 ? vec2(f * rim.x, k < 1.0 ? -rim.y : rim.y) : vec2(k < 3.0 ? -rim.x : rim.x, f * rim.y);
	}
	p = from + vec3(start, 0.0) + push_ * slow + wind * go - vec3(0.0, 0.0, 0.5 * fall * go * go);
	v = push_ * exp(-drag * go) + wind - vec3(0.0, 0.0, fall * go);
	return go;
}
"""
## Gotas, chispas y goterones: se alargan con su velocidad.
const DROPS := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform float glow = 0.0;              // 1: solo da luz
uniform vec3 hot = vec3(1.0, 0.74, 0.28);   // y con que color sale
uniform float shutter = 0.018;
uniform float ground = -70.0;
varying vec4 ink;
varying vec2 uv_;
varying float long_;
void vertex() {
	vec3 p, v; vec4 s2;
	float go = flown(INSTANCE_CUSTOM, p, v, s2);
	vec3 q0 = to_screen * vec3(p.xy, 1.0) + up * p.z, q1 = to_screen * vec3(p.xy - v.xy * shutter, 1.0) + up * (p.z - v.z * shutter);
	vec2 a = q0.xy / q0.z, along = a - q1.xy / q1.z;
	float l = length(along);
	along = l > 0.01 ? along / l : vec2(1.0, 0.0);
	float w = size * (0.35 + 1.1 * s2.z * s2.z) * mix(1.0, 0.45, clamp(go / life, 0.0, 1.0));
	vec2 dot_ = a - along * l * (0.5 - VERTEX.x * 0.5) + along * VERTEX.x * w + vec2(-along.y, along.x) * VERTEX.y * w;
	vec4 base = seen(p);
	VERTEX = vec3((dot_.x - 515.0) / 285.0 * aspect * -base.z, -(dot_.y - 300.0) / 300.0 * -base.z, base.z);
	uv_ = UV * 2.0 - 1.0;
	long_ = l / max(w, 0.01);
	float on = step(0.0, go) * smoothstep(0.0, 0.05, go) * (1.0 - smoothstep(life * 0.55, life, go)) * smoothstep(ground - 1.0, ground + 1.0, p.z);
	vec3 tint = mix(one, two, s2.w);
	// Lo que arde sale casi blanco y se apaga en el aire.
	tint = mix(mix(tint, hot, glow * smoothstep(0.32, 0.0, go / life) * (0.4 + 0.6 * s2.x)), one * 0.28, glow * smoothstep(0.25, 0.95, go / life));
	ink = vec4(tint, on * power);
}
void fragment() {
	vec2 k = vec2(max(abs(uv_.x) * (1.0 + long_ * 0.5) - long_ * 0.5, 0.0), uv_.y);
	float r = length(k) + (n(uv_ * 40.0 + ink.g * 900.0) - 0.5) * 0.7 * glow;
	float a = smoothstep(1.0, 0.55 - 0.3 * glow, r) * ink.a;
	vec3 c = ink.rgb * mix(1.0 + 0.9 * smoothstep(0.7, 0.0, length(uv_ - vec2(0.15, 0.35))) - 0.45 * smoothstep(0.0, -0.9, uv_.y), 1.35 - 0.6 * r, glow);
	ALPHA = a * (1.0 - glow * 0.45);
	ALBEDO = inked(c * a, ALPHA);
}
"""

## Polvo, humo, niebla y nieve: bocanadas que crecen y se deshacen. `size`, en unidades de mesa.
const PUFFS := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform float grow = 1.8;
uniform float thick = 0.55;
uniform float flat_ = 0.75;
uniform float ground = -200.0;
varying vec4 ink;
varying vec2 uv_;
varying vec2 own;
void vertex() {
	vec3 p, v; vec4 s2;
	float go = flown(INSTANCE_CUSTOM, p, v, s2), k = clamp(go / life, 0.0, 1.0);
	p.z = max(p.z, ground);
	vec3 q0 = to_screen * vec3(p.xy, 1.0) + up * p.z, q1 = to_screen * vec3(p.x + 1.0, p.y, 1.0) + up * p.z;
	vec2 a = q0.xy / q0.z;
	float w = size * (0.55 + 0.9 * s2.z) * (1.0 + grow * (1.0 - exp(-3.0 * k))) * length(q1.xy / q1.z - a);
	vec2 dot_ = a + VERTEX.xy * vec2(1.0, flat_) * w;
	vec4 base = seen(p);
	VERTEX = vec3((dot_.x - 515.0) / 285.0 * aspect * -base.z, -(dot_.y - 300.0) / 300.0 * -base.z, base.z);
	uv_ = UV * 2.0 - 1.0;
	own = s2.xy * 190.0;
	ink = vec4(mix(one, two, s2.w), step(0.0, go) * smoothstep(0.0, 0.10, k) * (1.0 - smoothstep(0.35, 1.0, k)) * power);
}
void fragment() {
	float r = length(uv_), puff = n(own + uv_ * 30.0 + vec2(t * 2.0, 0.0)) * 0.62 + n(own.yx + uv_ * 72.0 - t * 3.0) * 0.38;
	float a = smoothstep(0.02, 0.75, (1.0 - r) * 1.25 + (puff - 0.5) * 2.1 - 0.12) * smoothstep(1.0, 0.82, r) * ink.a * thick;
	ALPHA = a;
	ALBEDO = laid(ink.rgb * (0.66 + 0.62 * puff + 0.30 * dot(uv_, vec2(-0.45, -0.60))), a);
}
"""
## Lo que gira alrededor de una casilla y sube: granos, hojas, petalos o hilos de aire.
const WHIRL := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform vec3 from;
uniform float age = 0.0;
uniform float life = 1.0;
uniform float spread = 0.0;
uniform float loop = 0.0;              // vuelven a salir cada tantos segundos
uniform vec2 ring = vec2(30.0, 44.0);  // a que distancia giran, de menos a mas
uniform float widen = 1.0;             // y cuanto se abre ese giro al subir
uniform float tall = 1.22;             // la casilla es mas alta que ancha
uniform float turn = 3.0;              // radianes por segundo
uniform vec2 climb = vec2(8.0, 26.0);
uniform float size = 1.4;
uniform float leaf = 0.0;              // 1: hoja o petalo que da vueltas; 0: grano
uniform float streak = 0.0;            // grano alargado por donde va, en radianes
uniform float power = 1.0;
uniform vec3 one : source_color;
uniform vec3 two : source_color;
varying vec4 ink;
varying vec2 uv_;
varying float flip;
varying float long_;
vec3 path(vec4 s, float go, float k) {
	float r = mix(ring.x, ring.y, s.y) * mix(1.0, widen, k), a = s.x * TAU + turn * (0.7 + 0.6 * s.w) * go;
	return from + vec3(cos(a) * r, sin(a) * r * tall, mix(climb.x, climb.y, s.z) * go);
}
vec2 flat_(vec3 p) { vec3 q = to_screen * vec3(p.xy, 1.0) + up * p.z; return q.xy / q.z; }
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float span = loop > 0.0 ? loop * (0.7 + 0.6 * s.w) : life, go = age - s.w * spread;
	if (loop > 0.0) {
		float turns = t / span + s.z * 7.0;
		go = fract(turns) * span;
		s.xy = fract(s.xy + floor(turns) * vec2(0.37, 0.71));
	}
	float k = clamp(go / span, 0.0, 1.0);
	vec3 p = path(s, go, k);
	vec2 a = flat_(p), along = flat_(path(s, go + max(streak, 0.05) / max(abs(turn), 0.1), k)) - a;
	float l = length(along);
	along = l > 0.001 ? along / l : vec2(1.0, 0.0);
	l *= step(0.001, streak);
	float w = size * (0.6 + 0.8 * s.z), spin = t * (2.0 + 3.0 * s.w) * sign(s.x - 0.5) + s.y * 40.0;
	flip = cos(t * (3.0 + 4.0 * s.z) + s.x * 50.0);
	vec2 side = vec2(-along.y, along.x), dot_;
	if (leaf > 0.5) dot_ = a + mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * (VERTEX.xy * vec2(1.0, 0.56 * (0.25 + 0.75 * abs(flip)))) * w;
	else dot_ = a + along * (VERTEX.x * (w + l * 0.5)) + side * VERTEX.y * w;
	vec4 base = seen(p);
	VERTEX = vec3((dot_.x - 515.0) / 285.0 * aspect * -base.z, -(dot_.y - 300.0) / 300.0 * -base.z, base.z);
	uv_ = UV * 2.0 - 1.0;
	long_ = l * 0.5 / w;
	ink = vec4(mix(one, two, s.w), step(0.0, go) * smoothstep(0.0, 0.14, k) * (1.0 - smoothstep(0.55, 1.0, k)) * power);
}
void fragment() {
	float a; vec3 c = ink.rgb;
	if (leaf > 0.5) {
		float wide = (1.0 - uv_.x * uv_.x) * (0.62 + 0.30 * uv_.x);
		a = smoothstep(wide, wide - 0.25, abs(uv_.y)) * ink.a;
		c *= (flip > 0.0 ? 1.0 : 0.62) * (0.86 + 0.30 * step(0.0, uv_.y)) + 0.35 * smoothstep(0.12, 0.0, abs(uv_.y));
	} else {
		float r = long_ > 0.2 ? abs(uv_.y) : length(uv_);
		a = pow(max(1.0 - r, 0.0), 1.4) * (long_ > 0.2 ? smoothstep(1.0, 0.1, abs(uv_.x)) : 1.0) * ink.a;
	}
	ALPHA = a;
	ALBEDO = laid(c, a);
}
"""

## El hueco de las casillas de cada mesa: RUGS, `hole` y `cut`. Su centro queda 8 mas alla que la carta.
const HOLES := {"arena": [Vector4(32, 43, 1, 11), 11.0], "torre": [Vector4(33, 43.6, 1, 10.5), 10.5], "virtual": [Vector4(32, 43, 1, 13.5), 0.0],
	"orbital": [Vector4(32, 43, 11, 0), 0.0], "cubo": [Vector4(32.5, 43.5, 1, 0), 0.0], "steel": [Vector4(36.8, 47.6, 6, 0), 0.0]}
const MIDDLE := Vector2(524.5, 301.5)

var level := "full"                # LauncherSettings.land_life: "full" o "soft"
var relief: Node2D                 # duel_relief_kaiba.gd
var field: Node2D                  # duel_field_visual.gd
var visual: Node                   # DuelPresentation
var stats: Node                    # duel_card_stats.gd: las cifras que da el motor
var attack: Node                   # duel_attack_fx.gd, o null
var magic: Node                    # duel_spell_kaiba.gd, o null
var shake: Node                    # duel_shake.gd, o null
var hop: Node                      # duel_card_hop.gd, o null
var board: Node2D                  # las cartas de la mesa
var damage: Node2D                 # duel_field_damage_kaiba.gd, o null
var rocking: Array = []            # lo que se mece con la mesa: todo menos el paisaje

var _port := SubViewport.new()
var _screen := TextureRect.new()
var _land := ""                    # terreno en marcha, si tiene efectos
var _own: RefCounted               # y su archivo de lands_kaiba/
var _leaving := false              # se va o lo cambian por otro
var _cells := []                   # {p, z, at, object, here, lying, sign, shown, wait, gap, lift, node, paint, ferns, leaf}
var _blows := PackedVector4Array()
var surge := 0.0                   # un monstruo pesado acaba de caer: 1 y baja
var _bursts := []                  # {node, paint, age, life}
var _time := 0.0
var _calm := 1.0
var _look := 0.0                   # para la siguiente mirada a las cifras
var _rest := 0.0                   # y para llenar la siguiente casilla: si se vacian varias, van en cadena
var _started := false
var _floating := false
var rock := 0.0                    # fuerza del vaiven que espera a que acabe el temblor
var _soaked := 0.0
var _style := {}
var _rng := RandomNumberGenerator.new()


func has(terrain: String) -> bool:
	return Relief.has(terrain) and relief.land(terrain).lives


func _init(how := "full") -> void:
	name = "ReliefAlive"
	level = how
	_blows.resize(4)
	_port.own_world_3d = true
	_port.transparent_bg = true
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_port.gui_disable_input = true
	_port.positional_shadow_atlas_size = 0
	_port.msaa_3d = Viewport.MSAA_2X
	add_child(_port)
	var lens := Camera3D.new()
	lens.fov = 90.0
	lens.near = 0.05
	lens.far = 400.0
	_port.add_child(lens)
	_screen.position = DuelCamera.FIELD.position
	_screen.size = DuelCamera.FIELD.size
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.texture = _port.get_texture()
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_screen.material = paint
	_screen.visible = false
	add_child(_screen)
	for p in 2:
		for z in 5: _cells.append({"p": p, "z": z, "at": DuelGeometry.zone(p, z), "mid": Vector2(0, 8 - 16 * p), "object": {}, "here": false, "lying": false, "sign": 0.0, "shown": 0.0, "wait": -1.0, "gap": -1.0, "lift": 0.0, "node": null})


func _exit_tree() -> void:
	_sink()


## Los shaders que conviene preparar al poner la mesa (duel_relief_kaiba.gd, _warm_up).
func codes() -> Array:
	var result := [whole(DROPS), whole(PUFFS), whole(WHIRL)]
	for terrain: String in Relief.LANDS:
		var own: RefCounted = relief.land(terrain)
		if not own.lives: continue
		if own.rug != "": result.append(RUGS % [Relief.COMMON + INK, own.rug])
		result.append_array(own.codes(self))
	return result


static func whole(code: String) -> String:
	return code % (Relief.COMMON + INK + (FLIGHT if "flown(" in code else ""))


## Otro duelo en la misma mesa.
func reset() -> void:
	_started = false
	_blows.fill(Vector4.ZERO)
	surge = 0.0
	rock = 0.0
	for burst: Dictionary in _bursts: burst["node"].queue_free()
	_bursts.clear()
	for cell: Dictionary in _cells: cell.merge({"object": {}, "here": false, "sign": 0.0, "shown": 0.0, "wait": -1.0, "gap": -1.0}, true)


# --- lo que pasa en el duelo -------------------------------------------------------------------

## Un golpe en la mesa: `power` de 0 a 1.
func blow(at: Vector2, power: float) -> void:
	if _land == "" or level != "full": return
	_ripple(at, lerpf(0.55, 1.0, power))
	_own.blow(self, at, power)


## Cae un monstruo en su casilla, con ese peso (duel_slam.gd).
func thud(p: int, z: int, weight: float) -> void:
	if _land == "" or level != "full" or weight < HEAVY: return
	var at := DuelGeometry.zone(p, z)
	_ripple(at, lerpf(0.5, 0.85, weight))
	_own.thud(self, at, weight)


func _ripple(at: Vector2, power: float) -> void:
	var oldest := 0
	for i in 4:
		if _blows[i].w <= 0.0:
			oldest = i
			break
		if _blows[i].z > _blows[oldest].z: oldest = i
	_blows[oldest] = Vector4(at.x, at.y, 0.0, power)


## Lo mismo por los dos costados de la mesa, hacia fuera.
func edges(code: String, many: int, life: float, values: Dictionary) -> void:
	for side: float in [-1.0, 1.0]:
		burst(code, many, Vector3(MIDDLE.x + side * 282.0, 300, -26), life, values.merged({"area": Vector2(14, 440), "toward": 0.0 if side > 0.0 else PI, "fan": 2.2}))


func _fill(cell: Dictionary) -> void:
	if _own.rug != "": cell["gap"] = 0.0
	_own.fill(self, Vector3(cell["at"].x, cell["at"].y + cell["mid"].y, 2.0))


# --- a la mesa ---------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if field == null or visual == null or relief == null: return
	if _style.is_empty(): _aim()
	var now: int = field.current_terrain
	var terrain: String = FieldVisual.NAMES[now] if now == field.target_terrain and now >= 0 and now < FieldVisual.NAMES.size() else ""
	if not has(terrain): terrain = ""
	if terrain != _land and (terrain == "" or not _shows()): _change(terrain)
	_leaving = terrain != _land
	_time += delta
	_calm = move_toward(_calm, 0.0 if visual.busy() or _casting() else 1.0, delta * 3.0)
	_watch(delta, not _leaving and _land != "")
	_stir(delta)
	_soak(delta, terrain)
	if _land != "" and not _leaving and level == "full": _own.live(self, delta)
	_show(delta)


func _aim() -> void:
	var h: Basis = DuelCamera.style["to_screen"] if DuelCamera.enabled() else Basis.IDENTITY
	var up: Vector3 = DuelCamera.style["up"] if DuelCamera.enabled() else Vector3(0, -0.72, 0)
	var eye := Vector3.ZERO
	if absf(up.z) > 1e-9: eye = Basis(h.x, h.y, up).inverse() * -h.z
	_style = {"to_screen": h, "up": up, "eye": eye, "aspect": DuelCamera.FIELD.size.x / DuelCamera.FIELD.size.y}


func _shows() -> bool:
	return _cells.any(func(cell: Dictionary) -> bool: return cell["node"] != null)


## Un campo se va: lo suyo se retira antes que el paisaje. El siguiente empieza de cero.
func _change(terrain: String) -> void:
	_land = terrain
	_own = relief.land(terrain) if terrain != "" else null
	for cell: Dictionary in _cells:
		cell["sign"] = 0.0
		cell["wait"] = -1.0
	rock = 0.0


func _casting() -> bool:
	return magic != null and magic.busy()


func _watch(delta: float, on: bool) -> void:
	_look -= delta
	_rest -= delta
	var count := on and _look <= 0.0
	if count: _look = 0.25
	for cell: Dictionary in _cells:
		var object: Dictionary = visual.table.field[cell["p"]][cell["z"]]
		var card := int(object.get("card", -1))
		cell["here"] = card >= 0 and not object.has("moving") and not visual.aloft(object) and not visual.hides(cell["at"])
		if cell["here"]:
			cell["object"] = object
			cell["lying"] = bool(object.get("defense", false))
			cell["wait"] = -1.0
			if cell["gap"] >= 0.0: cell["gap"] = maxf(cell["gap"], _own.ends - 0.5) if _own != null else -1.0
		elif card < 0 and not cell["object"].is_empty():
			cell["object"] = {}
			if on and _started and level == "full": cell["wait"] = 0.0
		if count: cell["sign"] = _sign(cell) if cell["here"] and bool(object.get("face", false)) else 0.0
		if cell["wait"] >= 0.0:
			cell["wait"] += delta
			if card < 0 and _rest <= 0.0 and cell["wait"] > AFTER_BLOW and (not _casting() and (attack != null and attack.busy() or not visual.busy()) or cell["wait"] > PATIENCE):
				cell["wait"] = -1.0
				_rest = 0.11
				_fill(cell)
	_started = true


## Si el campo le da fuerza (1) o se la quita (-1), segun el motor.
func _sign(cell: Dictionary) -> float:
	if stats == null or stats._duel == null: return 0.0
	var m = stats._duel.m
	var zone := DuelMem.zone(cell["p"], cell["z"])
	if m.u16(zone) & 0xfff == 0: return 0.0
	var given := 0
	for p in 2:
		if int(visual.table.field[p][10].get("card", -1)) < 0: continue
		# Lo que cambia si el motor da el campo por anulado (como duel_aids.gd, _given).
		var flags := DuelMem.zone(p, 10) + 0x8f
		var kept: int = m.u8(flags)
		var with: Array = stats._current(cell["p"], cell["z"])
		m.set_u8(flags, kept | 4)
		var without: Array = stats._current(cell["p"], cell["z"])
		m.set_u8(flags, kept)
		given += int(with[0]) - int(without[0])
	return signf(given)


func _stir(delta: float) -> void:
	var any := false
	for i in 4:
		if _blows[i].w <= 0.0: continue
		_blows[i].z += delta
		if _blows[i].z > BLOW: _blows[i] = Vector4.ZERO
		any = true
	surge = maxf(surge - delta / 1.3, 0.0)
	relief.blows = _blows if any or surge > 0.0 else PackedVector4Array()
	relief.surge = surge * surge * (3.0 - 2.0 * surge)
	if rock > 0.0 and shake != null and shake.idle():
		shake.rock(rocking, 9.0 * rock, 1.5)
		rock = 0.0


## El campo se mete en las grietas de la mesa.
func _soak(delta: float, terrain: String) -> void:
	if damage == null or not damage.has_method("soak"): return
	relief.hurt = 0.0
	if level == "full":
		for half: Dictionary in damage._halves: relief.hurt = maxf(relief.hurt, float(half["level"]) * 0.25)
	var kind := int(relief.land(terrain).soak) if terrain != "" else 0
	var want := 1.0 if kind > 0 and level == "full" else 0.0
	if want == 0.0 and _soaked == 0.0: return
	_soaked = move_toward(_soaked, want, delta / 1.4)
	damage.soak(kind, _soaked, Relief._common("noise"), relief.land(terrain).soak_tone if terrain != "" else Color.WHITE)



# --- dibujo ------------------------------------------------------------------------------------

func painted(code: String, values := {}) -> ShaderMaterial:
	var paint: ShaderMaterial = relief._paint(code, values)
	for key: String in _style: paint.set_shader_parameter(key, _style[key])
	paint.set_shader_parameter("noise", Relief._common("noise"))
	return paint


func burst(code: String, many: int, from: Vector3, life: float, values: Dictionary) -> void:
	var node: GeometryInstance3D
	if many == 0:                      # una lamina que el shader levanta
		node = MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.orientation = PlaneMesh.FACE_Z
		sheet.subdivide_width = 120
		sheet.subdivide_depth = 8
		node.mesh = sheet
	else:
		node = flock(quad(), many)
	cast(node, code, from, life, values)


## Lo mismo con una malla ya hecha; se retira sola al acabar.
func cast(node: GeometryInstance3D, code: String, from: Vector3, life: float, values: Dictionary) -> void:
	var late: float = values.get("late", 0.0)
	var paint := painted(whole(code), values)
	paint.set_shader_parameter("from", from)
	paint.set_shader_parameter("life", life)
	paint.set_shader_parameter("age", -late)
	paint.render_priority = 1          # encima del suelo
	relief._put(node, paint, _port)
	_bursts.append({"node": node, "paint": paint, "age": -late, "life": life + float(values.get("spread", 0.0))})


## La foto y el mapa del paisaje, para el suelo de una casilla o para lo que lleve su color.
func pictures(terrain: String) -> Dictionary:
	if not Relief._open.has(terrain): return {}
	return {"photo": Relief._open[terrain][0], "map": Relief._open[terrain][1], "view_x": Relief.VIEW[0], "view_y": Relief.VIEW[1], "view_w": Relief.VIEW[2]}


func pictured(cell: Dictionary, terrain: String) -> void:
	var found := pictures(terrain)
	for key: String in found: cell["paint"].set_shader_parameter(key, found[key])


func flock(mesh: Mesh, many: int) -> MultiMeshInstance3D:
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.mesh = mesh
	flock.instance_count = many
	for i in many:
		flock.set_instance_transform(i, Transform3D.IDENTITY)
		flock.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var result := MultiMeshInstance3D.new()
	result.multimesh = flock
	return result


static func quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	return quad


func _open(cell: Dictionary) -> void:
	cell["node"] = Node3D.new()
	_port.add_child(cell["node"])
	cell["paint"] = null
	cell["leaf"] = null
	var rug := MeshInstance3D.new()
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = RUG
	sheet.subdivide_width = 52
	sheet.subdivide_depth = 60
	rug.mesh = sheet
	var shape: Array = HOLES.get(LauncherSettings.field, HOLES["cubo"])
	if field.ModernField.deep: shape = load("res://scenes/duel/duel_table_kaiba.gd").TABLES[LauncherSettings.field].get_script_constant_map().get("HOLE", shape)
	cell["paint"] = painted(RUGS % [Relief.COMMON + INK, _own.rug], {"at": cell["at"], "mid": cell["mid"], "hole": shape[0], "cut": shape[1], "hexed": 1.0 if relief.look == "hex" else 0.0})
	relief._put(rug, cell["paint"], cell["node"])
	_own.dress(self, cell, shape)


func _show(delta: float) -> void:
	var any := not _bursts.is_empty()
	var floats: Vector2 = _own.floats if _own != null else Vector2.ZERO
	var lifted := false
	for cell: Dictionary in _cells:
		var want: float = cell["sign"] if cell["here"] and _land != "" and not _leaving else 0.0
		cell["shown"] = move_toward(cell["shown"], want, delta / (0.9 if want != 0.0 else 0.28))
		if cell["gap"] >= 0.0:
			cell["gap"] += delta * (4.0 if _leaving or _land == "" else 1.0)
			if cell["gap"] > (_own.ends if _own != null else 7.0): cell["gap"] = -1.0
		var sway := sin(_time * 1.5 + cell["z"] * 1.9 + cell["p"] * 2.6)
		cell["lift"] = (floats.x + floats.y * sway * _calm) * cell["shown"] * (1.0 if cell["shown"] > 0.0 else 0.35)
		cell["roll"] = 0.010 * sin(_time * 1.1 + cell["z"] * 2.3) * _calm * absf(cell["shown"]) if floats != Vector2.ZERO else 0.0
		lifted = lifted or cell["lift"] != 0.0
		if cell["shown"] == 0.0 and cell["gap"] < 0.0:
			if cell["node"] != null:
				cell["node"].queue_free()
				cell["node"] = null
			continue
		any = true
		if cell["node"] == null:
			if _land == "": continue
			_open(cell)
		var paint: ShaderMaterial = cell["paint"]
		if paint != null:
			paint.set_shader_parameter("t", _time)
			paint.set_shader_parameter("shown", cell["shown"])
			paint.set_shader_parameter("gap", cell["gap"])
			paint.set_shader_parameter("lifted", maxf(cell["lift"], 0.0))
			paint.set_shader_parameter("half_", Vector2(36, 25) if cell["lying"] else Vector2(25, 36))
		if cell["leaf"] == null: continue
		cell["leaf"].set_shader_parameter("t", _time)
		cell["leaf"].set_shader_parameter("shown", absf(cell["shown"]))
		cell["leaf"].set_shader_parameter("gap", cell["gap"])
		cell["leaf"].set_shader_parameter("power", absf(cell["shown"]))
	for burst: Dictionary in _bursts:
		burst["age"] += delta
		burst["paint"].set_shader_parameter("age", burst["age"])
		burst["paint"].set_shader_parameter("t", _time)
		if burst["age"] > burst["life"]: burst["node"].queue_free()
	_bursts = _bursts.filter(func(burst: Dictionary) -> bool: return burst["age"] <= burst["life"])
	_screen.visible = any
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS if any else SubViewport.UPDATE_DISABLED
	if any: _fit()
	if lifted and not _floating:
		# Al conectarse ahora va detras de la camara, que escribe antes su transformacion (como duel_card_hop.gd).
		RenderingServer.frame_pre_draw.connect(_lift)
		_floating = true
	elif not lifted: _sink()


func _fit() -> void:
	var rows := minf(600.0 * absf(get_viewport().get_screen_transform().get_scale().y * get_global_transform_with_canvas().get_scale().y), Relief.TALLEST)
	var size := Vector2i(int(rows * 0.95), int(rows)).max(Vector2i(285, 300))
	if _port.size != size: _port.size = size


# --- la carta que flota ------------------------------------------------------------------------

func _sink() -> void:
	if not _floating: return
	_floating = false
	RenderingServer.frame_pre_draw.disconnect(_lift)
	for cell: Dictionary in _cells: cell["lift"] = 0.0
	_lift()


func _lift() -> void:
	# Con un monstruo pesado cayendo manda su salto.
	if board == null or not is_instance_valid(board) or hop != null and is_instance_valid(hop) and hop._active: return
	for sprite: Node in board.get_children():
		if not sprite is Sprite2D or not sprite.has_meta("cell"): continue
		var spot: Vector2i = sprite.get_meta("cell")
		if spot.y > 4: continue
		var cell: Dictionary = _cells[spot.x * 5 + spot.y]
		var shown: Transform2D = DuelCamera.affine_at(sprite.position, true) * sprite.transform
		if cell["lift"] != 0.0:
			var center := DuelCamera.project(sprite.position)
			var pose := Transform2D(cell["roll"], Vector2.ONE * (1.0 + 0.006 * cell["lift"]), 0.0, center - Vector2(0, cell["lift"]))
			shown = pose * Transform2D(0.0, -center) * shown
		elif _floating: continue
		RenderingServer.canvas_item_set_transform(sprite.get_canvas_item(), shown)

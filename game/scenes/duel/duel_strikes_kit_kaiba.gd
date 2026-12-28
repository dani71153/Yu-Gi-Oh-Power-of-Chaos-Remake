extends RefCounted
## Taller de los ataques por familia de Kaiba (Pen de Kaiba, K30, K32 y K33): lo que comparten las armas de
## duel_strikes_*_kaiba.gd y los campeones de duel_champions_*_kaiba.gd. Quien los elige y les da la hora es
## duel_attack_machines_kaiba.gd.
##
## Todos se montan como si atacara el jugador de abajo, con las constantes HIT (el golpe llega: ahi se espera el
## resultado), ENDS (final) y BREAKS (de HIT a que la carta del rival se rompe). Con `take` la carta del rival la
## rompe el propio ataque; sin el, se deshace en cubos como siempre (duel_attack_kaiba.gd).

const Rigs := preload("res://scenes/duel/duel_monsters_attack_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S
const GLINT := Color(0.97, 0.97, 1.0)

## Grietas que se abren en la mesa, con luz dentro.
const CRACKS := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float age = 0.0;
uniform float open = 0.0;
uniform vec3 tone : source_color;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x) / 6.2832 + 0.5;
	float best = 9.0;
	float dark = 0.0;
	for (int k = 0; k < 11; k++) {
		float id = float(k);
		float way = (id + 0.7 * h(id + 1.0)) / 11.0;
		float long = (0.45 + 0.55 * h(id + 2.0)) * open;
		float bend = 0.030 * sin(r * 13.0 + id * 2.0) + 0.018 * sin(r * 31.0 + id * 5.0) + 0.05 * (h(id + 3.0) - 0.5) * r;
		float d = abs(fract(a - way - bend + 0.5) - 0.5) * 6.2832 * r;
		float wide = 0.030 * (1.0 - r / max(long, 0.01));
		if (r < long) best = min(best, d / max(wide, 0.001));
	}
	float gap = smoothstep(1.0, 0.7, best);
	float lip = smoothstep(2.2, 1.0, best) * (1.0 - gap);
	float fade = 1.0 - smoothstep(0.55, 1.0, age);
	ALBEDO = (tone * smoothstep(0.7, 0.0, best) * (0.9 - age * 0.8) + vec3(0.30, 0.28, 0.25) * lip * 0.5) * fade;
	ALPHA = clamp(gap + 0.4 * lip, 0.0, 1.0) * fade;
}
"""

## Sello en el suelo: dos aros con runas y una estrella que gira.
const SEAL := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
uniform float t = 0.0;
uniform float open = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float line(float d, float w) { return smoothstep(w, w * 0.3, abs(d)) + 0.25 * smoothstep(w * 5.0, 0.0, abs(d)); }
void fragment() {
	vec2 q = (UV * 2.0 - 1.0) / max(open, 0.01);
	float r = length(q);
	float a = atan(q.y, q.x);
	float k = line(r - 0.95, 0.012) + line(r - 0.76, 0.010) + 0.7 * line(r - 0.40, 0.009);
	float g = (a + t * 0.9) / 6.28318 * 26.0;
	vec2 c = vec2(fract(g), (r - 0.795) / 0.12);
	float id = floor(g);
	if (c.y > 0.0 && c.y < 1.0) {
		float bars = step(0.2, c.x) * step(c.x, 0.32) + step(0.62, c.x) * step(c.x, 0.74) * step(0.35, h(vec2(id, 1.0))) + step(abs(c.y - h(vec2(id, 2.0))), 0.09) * step(0.2, c.x) * step(c.x, 0.74);
		k += clamp(bars, 0.0, 1.0) * 0.8;
	}
	for (int i = 0; i < 6; i++) {
		float w = float(i) * 1.0472 - t * 0.6;
		k += step(r, 0.76) * line(dot(q, vec2(cos(w), sin(w))) - 0.38, 0.008) * 0.8;
	}
	ALBEDO = mix(tone, vec3(1.0), 0.25) * k * power * step(r, 1.0);
	ALPHA = 0.0;
}
"""

## Agua sobre la mesa: ondas que se abren y espuma en el borde.
const POOL := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float t = 0.0;
uniform float open = 0.0;
uniform float power = 1.0;
uniform vec3 tone : source_color;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = atan(q.y, q.x);
	float wob = 0.05 * sin(a * 3.0 + t * 2.0) + 0.02 * sin(a * 8.0 - t * 3.0);
	float r = length(q) / max(open * (0.92 + wob), 0.01);
	if (r > 1.0) discard;
	float n = noise(q * 5.0 + t * 0.7) * 0.6 + noise(q * 11.0 - t) * 0.4;
		float swellw = 0.5 + 0.5 * sin(r * 21.0 - t * 15.0 + n * 2.2);
	float light = pow(max(swellw, 0.0), 5.0);
	vec3 c = mix(vec3(0.004, 0.045, 0.13), tone * 0.75, 0.20 + 0.55 * swellw * n + 0.25 * r);
	c += mix(tone, vec3(1.0), 0.70) * light * (0.16 + 0.45 * r) * (0.5 + 0.9 * n);
	float foam = smoothstep(0.86, 0.96, r + 0.13 * (n - 0.5)) * (0.55 + 0.6 * n);
	c = mix(c, vec3(0.86, 0.95, 1.0), clamp(foam, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = mix(0.80, 1.0, foam) * smoothstep(1.0, 0.93, r) * power;
}
"""

## Carta con el mordisco: `bite` y `radius`, en medidas de carta. `sick` 0-1, lo que ha avanzado la
## infeccion desde ahi; `gone` 0-1, lo que ya se ha deshecho.
const BITTEN := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;" + Forge.NOISE + """
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 bite = vec2(0.0, 999.0);
uniform vec2 from = vec2(0.0, 30.0);
uniform float radius = 16.0;
uniform float sick = 0.0;
uniform float gone = 0.0;
uniform float dim = 1.0;
uniform float t = 0.0;
uniform vec3 tone : source_color;
void fragment() {
	vec2 spot = (UV - 0.5) * vec2(50.0, 72.0);
	vec2 w = spot - bite;
	float teeth = radius - 1.8 + 3.6 * abs(sin(atan(w.y, w.x) * 6.0 + 0.4)) + 1.2 * noise(spot * 0.6);
	float hole = length(w) - teeth;
	if (hole < 0.0) discard;
	float d = length(spot - from);
	float rough = noise(spot * 0.13 + 4.0) * 0.6 + noise(spot * 0.34) * 0.4;
	float front = sick * 105.0 - d + 26.0 * (rough - 0.5);
	float dust = gone * 112.0 - d + 34.0 * (noise(floor(spot / 1.7) * 0.37) - 0.5) + 14.0 * (hash(floor(spot / 1.7)) - 0.5);
	if (gone > 0.0 && dust > 0.0) discard;
	vec3 c = texture(art, UV).rgb * dim * (1.0 - 0.5 * COLOR.r);
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	float bad = smoothstep(0.0, 9.0, front);
	float a = abs(noise(spot * 0.24 + 9.0) * 2.0 - 1.0);
	float b = abs(noise(spot * 0.55 + 2.0) * 2.0 - 1.0);
	float vein = max(smoothstep(0.15, 0.02, a), 0.6 * smoothstep(0.13, 0.02, b));
	float beat = 0.6 + 0.4 * sin(d * 0.22 - t * 12.0);
	c = mix(c, grey * vec3(0.62, 0.74, 0.34) * (0.35 + 0.85 * rough), bad * 0.80);
	c += tone * vein * smoothstep(-7.0, 2.0, front) * (0.15 + 0.50 * beat);
	c += tone * smoothstep(2.4, 0.0, abs(front)) * step(0.001, sick) * 0.8;
	c = mix(c, vec3(0.02, 0.03, 0.02), smoothstep(1.8, 0.0, hole) * 0.8) + tone * smoothstep(1.0, 0.0, abs(hole - 1.6)) * 0.7 * step(bite.y, 900.0);
	c += tone * smoothstep(5.0, 0.0, -dust) * step(0.001, gone) * 1.3;
	ALBEDO = c;
}
"""

## Reguero en el suelo: brasas que se apagan por donde ha pasado el chorro.
const SCORCH := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float head = 0.0;
uniform float cool = 0.0;
uniform float t = 0.0;
uniform vec3 tone : source_color;
void fragment() {
	float back = head - UV.y;
	if (back < 0.0) discard;
	float x = abs(UV.x * 2.0 - 1.0);
	float n = noise(vec2(UV.x * 7.0, UV.y * 22.0)) * 0.6 + noise(vec2(UV.x * 17.0, UV.y * 55.0)) * 0.4;
	float wide = 0.62 + 0.5 * (n - 0.5);
	float in_ = smoothstep(wide, wide - 0.25, x) * smoothstep(0.0, 0.06, UV.y);
	float vein = smoothstep(0.12, 0.0, abs(noise(vec2(UV.x * 10.0, UV.y * 34.0) + 4.0) - 0.5));
	float hot = clamp(1.0 - back * 2.2 - cool, 0.0, 1.0);
	float ember = clamp(1.0 - cool * 1.2, 0.0, 1.0);
	ALBEDO = (tone * (vein * 1.1 + 0.25 * n) * ember + vec3(1.0, 0.75, 0.35) * hot * n * 0.9) * in_;
	ALPHA = in_ * 0.72 * ember;
}
"""

const GHOST := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float power = 1.0;
uniform float bend = 0.0;
uniform vec3 tone : source_color;
void fragment() {
	// Medidas en anchos de media figura: y 0 en la coronilla, 4 en la punta del sudario.
	float y = UV.y * 4.0;
	float x = (UV.x - 0.5) * 2.0;
	float down = smoothstep(1.2, 4.0, y);
	x += (0.34 * sin(y * 1.7 - t * 9.0 + seed) + bend * down) * down;
	vec2 p = vec2(x, y);
	float m = abs(x);
	// Sudario: capucha alrededor del craneo y jirones que se afinan.
	float wide = y < 0.95 ? 0.86 * sqrt(clamp(1.0 - pow((0.95 - y) / 0.93, 2.0), 0.0, 1.0)) : 0.86 * pow(clamp(1.0 - (y - 0.95) / 3.05, 0.0, 1.0), 0.75);
	float rag = noise(vec2(x * 5.0 + seed, y * 1.6 - t * 4.0));
	float edge = wide - m - 0.42 * rag * smoothstep(0.8, 2.6, y);
	float body = smoothstep(0.0, 0.16, edge);
	float fold = 1.0 - abs(noise(vec2(x * 6.5 + 0.5 * sin(y * 2.0 + seed), y * 0.9 - t * 3.2 + seed)) * 2.0 - 1.0);
	float thread = smoothstep(0.80, 0.99, fold) * body;
	float rim = body * smoothstep(0.20, 0.02, edge);
	// Craneo: boveda, pomulos y quijada suelta.
	float vault = length(vec2(x, (y - 0.80) * 0.98)) - 0.55;
	float cheek = max(m - 0.40 + 0.10 * smoothstep(1.0, 1.3, y), abs(y - 1.12) - 0.24);
	float jaw = max(m - 0.30 + 0.22 * smoothstep(1.62, 1.86, y), abs(y - 1.68) - 0.16);
	float bone = min(min(vault, cheek), jaw);
	float skull = smoothstep(0.03, -0.03, bone);
	float round_ = clamp(1.0 - (x * x + pow(y - 0.72, 2.0) * 0.8) * 1.5, 0.0, 1.0);
	vec2 e = vec2(m - 0.235, y - 0.90);
	e = vec2(e.x * 0.94 + e.y * 0.34, e.y * 0.94 - e.x * 0.34);
	float sock = smoothstep(1.08, 0.88, length(e / vec2(0.185, 0.145)));
	float nose = smoothstep(0.03, 0.0, max(m - 0.02 - 0.5 * (y - 1.06), abs(y - 1.13) - 0.07));
	float teeth = step(1.27, y) * step(y, 1.36) * step(m, 0.25) + step(1.53, y) * step(y, 1.61) * step(m, 0.20);
	float gap = smoothstep(0.30, 0.10, abs(fract(x * 9.0) - 0.5) * 0.5 + 0.12);
	float maw = step(1.36, y) * step(y, 1.53) * step(m, 0.27);
	float dark_ = clamp(sock + nose + maw + teeth * (1.0 - gap) * 0.8, 0.0, 1.0);
	vec3 face = mix(tone * 0.22, vec3(0.80, 0.97, 1.0), round_ * 0.85 + 0.10) * (0.75 + 0.35 * noise(p * 6.0));
	face *= 1.0 - 0.55 * smoothstep(-0.10, 0.0, bone);
	face = mix(face, vec3(0.0, 0.02, 0.03), dark_) + tone * 1.6 * smoothstep(0.50, 0.0, length(e / vec2(0.10, 0.08))) * 0.9;
	vec3 cloth = vec3(0.0, 0.03, 0.05) * body + tone * (0.55 * thread + 0.75 * rim + 0.10 * body);
	float fade = 1.0 - smoothstep(2.4, 4.0, y);
	vec3 c = mix(cloth * fade, face, skull);
	ALBEDO = c * power * max(body, skull);
	ALPHA = clamp(mix(body * (0.60 + 0.2 * thread) * fade, 0.92, skull), 0.0, 1.0) * power * max(body, skull);
}
"""

## La carta se vuelve polvo dorado desde las esquinas.
const DECAY := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;" + Forge.NOISE + """
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tone : source_color;
uniform float gone = 0.0;
uniform float dim = 0.95;
uniform float t = 0.0;
void fragment() {
	vec2 q = UV * vec2(50.0, 72.0);
	float n = noise(q * 0.14) * 0.55 + noise(q * 0.42 + 5.0) * 0.30 + noise(q * 1.3) * 0.15;
	vec2 b = min(UV, 1.0 - UV);
	float eat = n * 0.75 + 0.9 * min(b.x, b.y) + 0.10;
	float d = eat - gone * 1.15;
	if (d < 0.0) discard;
	vec3 c = texture(art, UV).rgb * dim;
	float grey = dot(c, vec3(0.3, 0.6, 0.1));
	float old = smoothstep(0.30, 0.0, d) * step(0.001, gone);
	c = mix(c, vec3(grey) * vec3(0.55, 0.42, 0.20), old);
	c += mix(tone, vec3(1.0), 0.4) * smoothstep(0.045, 0.0, d) * step(0.001, gone) * 1.6;
	c += tone * step(0.90, noise(q * 2.2 + floor(t * 20.0))) * old;
	ALBEDO = c;
}
"""


## Chorro de llama continuo: bolas de fuego del color del dragon que corren de la boca al rival.
class Flow:
	const SPEED := 2.6                 # recorridos por segundo
	var balls := []


	## `make` monta una bola: fireball() del taller.
	func _init(make: Callable, many: int, color: Color) -> void:
		var warm := color.r > 0.9 and color.g < 0.6 and color.b < 0.3
		for i in many:
			var ball: MeshInstance3D = make.call(10, i * 1.37)
			if not warm: ball.material_override = _tinted(ball.material_override, color)
			balls.append(ball)


	static var _codes := {}


	## La misma llama en otro color: de blanco al tono y a su sombra.
	static func _tinted(paint: ShaderMaterial, color: Color) -> ShaderMaterial:
		var c := color.srgb_to_linear()
		var key := color.to_html()
		if not _codes.has(key):
			var made := Shader.new()
			made.code = paint.shader.code.replace("vec3(0.75, 0.07, 0.01)", "vec3(%f, %f, %f)" % [c.r * 0.42, c.g * 0.42, c.b * 0.42]) \
				.replace("vec3(1.7, 0.50, 0.05)", "vec3(%f, %f, %f)" % [c.r * 1.35 + 0.05, c.g * 1.35 + 0.05, c.b * 1.35 + 0.05]) \
				.replace("vec3(2.4, 1.7, 0.8)", "vec3(%f, %f, %f)" % [c.r * 1.3 + 0.55, c.g * 1.3 + 0.55, c.b * 1.3 + 0.55])
			_codes[key] = made
		var out := ShaderMaterial.new()
		out.shader = _codes[key]
		out.set_shader_parameter("seed", paint.get_shader_parameter("seed"))
		return out


	## `on`: desde cuando y hasta cuando sale de la boca; `now`, la hora; `thin` y `fat`, el grueso.
	func pose(from: Vector3, to: Vector3, now: float, on: Vector2, thin: float, fat: float, alive: float) -> void:
		var many := balls.size()
		for i in many:
			var turn := (now - on.x) * SPEED - i / float(many)
			var lap := floorf(turn)
			var u := turn - lap
			var left_at := now - u / SPEED   # cuando salio esta bola
			var ball: MeshInstance3D = balls[i]
			ball.visible = lap >= 0.0 and left_at <= on.y and alive > 0.02
			if not ball.visible: continue
			var sway := Vector3(sin(i * 2.4 + lap), cos(i * 1.7 + lap), sin(i * 3.1)) * 5.0 * S * u
			ball.position = from.lerp(to, u) + sway
			ball.scale = Vector3.ONE * lerpf(thin, fat, pow(u, 0.8)) * maxf(alive, 0.01) * 1.0
			(ball.material_override as ShaderMaterial).set_shader_parameter("age", 0.24 + 0.34 * u * u)


## Lo comun de los golpes por familia: camino en la mesa, marco de la carta, foco y carta rota.
class Blow extends Rigs.Striker:
	## Abanico de luz que deja un filo: UV.x a lo largo del giro, UV.y del puño a la punta.
	const FAN := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
uniform float head = 1.0;
uniform float long = 0.6;
void fragment() {
	float back = (head - UV.x) / long;
	if (back < 0.0 || back > 1.0) discard;
	float a = (1.0 - back) * (1.0 - back);
	float tip = smoothstep(0.55, 0.97, UV.y) * smoothstep(1.0, 0.985, UV.y);
	ALBEDO = (mix(tone, vec3(1.0), 0.75 * tip * a) * (0.10 + 0.9 * tip) + tone * 0.18 * UV.y) * a * power;
	ALPHA = 0.0;
}
"""
	## Trozos que saltan y caen: gotas de agua (bolas) o piedras (cajas, que ademas giran con `spin`).
	const CHUNKS := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float t = -1.0;
uniform float size = 1.0;
uniform float spin = 0.0;
uniform vec3 deep : source_color = vec3(0.24, 0.65, 0.82);
uniform vec3 bright : source_color = vec3(0.80, 0.92, 0.97);
varying float shade;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
vec3 turn(vec3 v, float a, float b) { v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz; v.yz = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * v.yz; return v; }
void vertex() {
	float id = float(INSTANCE_ID);
	float life = 0.55 + 0.45 * h(id + 1.0);
	float u = clamp((t - 0.10 * h(id + 2.0)) / life, 0.0, 1.0);
	float a = h(id + 3.0) * 6.2832;
	float far = (0.12 + 0.75 * h(id + 4.0)) * u * size;
	float high = (0.35 + 0.95 * h(id + 5.0)) * 4.0 * u * (1.0 - u) * size;
	float fat = (0.25 + 0.95 * pow(h(id + 6.0), 3.0)) * step(0.001, u) * step(u, 0.999) * (1.0 - smoothstep(0.85, 1.0, u));
	vec3 v = VERTEX * mix(vec3(1.0, 1.0 + 0.8 * abs(1.0 - 2.0 * u), 1.0), vec3(1.0, 0.7 + 0.5 * h(id + 7.0), 0.8 + 0.6 * h(id + 8.0)), step(0.01, spin));
	vec3 w = NORMAL;
	float g = u * spin;
	v = turn(v, g * (1.0 + h(id + 9.0)) + a, g);
	w = turn(w, g * (1.0 + h(id + 9.0)) + a, g);
	shade = clamp(0.45 + 0.5 * w.y + 0.3 * w.z - 0.2 * w.x, 0.0, 1.0);
	VERTEX = v * fat + vec3(cos(a) * far, high * 0.62, sin(a) * far);
}
void fragment() {
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float lit = spin > 0.01 ? shade : clamp(smoothstep(0.72, 0.95, shade) + 0.6 * rim * rim, 0.0, 1.0);
	ALBEDO = mix(deep, bright, lit);
}
"""
	var _way: Vector2                  # hacia el rival, en la mesa
	var _far: float
	var _gate: MeshInstance3D
	var _white: OmniLight3D
	var _shine: OmniLight3D
	var _parts := []                   # trozos de la carta rota: [nudo, hacia donde se va]
	var _cards: ShaderMaterial


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift: float, shield: bool, color: Color) -> void:
		super(forge, card, color, goal, lift, shield)
		_way = (goal - card).normalized()
		_far = goal.distance_to(card)
		_gate = _door(card, color, 1.8)
		_white = f.lamp(spot(-43, 78 * facing, 190), GLINT, 0.0, 5.0)
		_shine = f.lamp(_end + Vector3(0, 0.4, 0), color, 0.0, 2.4)


	## Punto del camino: 0 en su carta, 1 en el rival; `side`, a un lado.
	func _path(u: float, height: float, side := 0.0) -> Vector3:
		var p := at.lerp(_ground, u) + _way.orthogonal() * side
		return Forge.place(p.x, p.y, height)


	func _chunks(mesh: Mesh, many: int, look: Dictionary) -> MultiMeshInstance3D:
		return _swarm(mesh, many, f.paint(CHUNKS, look), [Color.WHITE], [], null, _end + Vector3(0, 4, 0) * S)


	## +Z mira al rival.
	func _ahead() -> Basis:
		return Basis(Vector3.UP, atan2(_way.x, _way.y))


	func _opening(t: float, until := 0.9) -> void:
		Forge.dial(_gate, 1.6 * swell(t, 0.02, 0.14, until - 0.3, until) * _left())


	func _fan(points: Callable, low: float, high: float, color: Color, steps := 40) -> MeshInstance3D:
		var tool := Forge._start()
		for i in steps + 1:
			var pair: Array = points.call(i / float(steps))   # [centro, direccion]
			for k in 2:
				tool.set_uv(Vector2(i / float(steps), k))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(pair[0] + pair[1] * (low if k == 0 else high) * S)
		for i in steps:
			for k: int in [0, 1, 3, 0, 3, 2]: tool.add_index(i * 2 + k)
		return f.add(tool.commit(), f.paint(FAN, {"tone": color}), Transform3D.IDENTITY, null, false)


	## Parte la carta del rival por rectas [angulo, distancia al centro], en sus medidas.
	func _slice(art: Texture2D, roll: float, lines: Array) -> void:
		var cuts := PackedVector3Array()
		for line: Array in lines: cuts.append(Vector3(cos(line[0]), sin(line[0]), line[1]))
		while cuts.size() < 3: cuts.append(Vector3(1, 0, 999))
		_cards = f.paint(SLICE, {"art": art, "cuts": cuts, "along": Vector3(99, 99, 99), "heat": 1.0})
		var whole := [PackedVector2Array([Vector2(-25, -36), Vector2(25, -36), Vector2(25, 36), Vector2(-25, 36)])]
		for i in lines.size():
			var n := Vector2(cuts[i].x, cuts[i].y)
			var next := []
			for poly: PackedVector2Array in whole:
				for s: float in [-1.0, 1.0]:
					var edge := n * cuts[i].z
					var wall := n.orthogonal() * 200
					var half := PackedVector2Array([edge - wall, edge + wall, edge + wall + n * 200 * s, edge - wall + n * 200 * s])
					for bit: PackedVector2Array in Geometry2D.intersect_polygons(poly, half): next.append(bit)
			whole = next
		var turn := Basis(Vector3.UP, -roll)
		for poly: PackedVector2Array in whole:
			var middle := Vector2.ZERO
			for p: Vector2 in poly: middle += p / poly.size()
			var hub := f.hub()
			var item := piece(poly, _cards, hub)
			item.position = Vector3(-middle.x, 0, -middle.y) * S
			hub.basis = turn
			_parts.append([hub, turn * Vector3(middle.x, 0, middle.y), turn])


	## `age`: segundos desde que se rompio; < 0, entera en la mesa y sin verse.
	func _scatter(age: float, push := 26.0, jump := 22.0) -> void:
		var u := clampf(age / 0.62, 0.0, 1.0)
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			var out := from.normalized() * push * sqrt(u)
			part[0].visible = age >= 0.0 and u < 1.0
			part[0].position = Forge.place(_ground.x + from.x + out.x, _ground.y + from.z + out.z, 1.0 + jump * sin(u * PI) * (0.6 + 0.3 * (i % 3)))
			part[0].basis = Basis(Vector3(from.z, 0, -from.x).normalized() if from.length() > 0.1 else Vector3.RIGHT, -0.5 * u) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.35, 1.0, u))
		_cards.set_shader_parameter("heat", 1.0 - 0.6 * u)


## Lo comun de estas armas: superficies que deforma un shader, humo de cohete y bolas de fuego.
class Arm extends Blow:
	const PLUME := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float head = 0.0;
uniform float age = 0.0;
uniform float power = 0.6;
uniform float seed = 0.0;
uniform vec3 tone : source_color = vec3(0.7, 0.72, 0.76);
varying float u;
void vertex() { u = UV.x; VERTEX += NORMAL * 0.01 * (7.0 * smoothstep(0.0, 0.5, head - u) + 6.0 * age); }
void fragment() {
	float back = head - u;
	if (back < 0.0) discard;
	float k = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float n = noise(vec2(u * 34.0 + seed, UV.y * 5.0)) * 0.6 + noise(vec2(u * 80.0, UV.y * 11.0 + seed)) * 0.4;
	float a = smoothstep(0.15, 0.95, k) * smoothstep(0.12 + 0.6 * age, 0.75 + 0.3 * age, n + 0.25) * smoothstep(0.0, 0.06, back) * smoothstep(0.0, 0.08, u) * (1.0 - age);
	ALBEDO = tone * (0.45 + 0.75 * n);
	ALPHA = a * power;
}
"""


	func _skin(around: int, along: int, code: String, values: Dictionary) -> MeshInstance3D:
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


	func _floor(size: Vector2, code: String, values: Dictionary, high := 1.8) -> MeshInstance3D:
		var mesh := PlaneMesh.new()
		mesh.size = size * S
		return f.add(mesh, f.paint(code, values), Transform3D(Basis.IDENTITY, Forge.place(_ground.x, _ground.y, high)), null, false)


	func _blaze(many: int, color := Color(1.0, 0.5, 0.1)) -> Array:
		return Flow.new(fireball, many, color).balls


	## Bolas de fuego que revientan en `place`; `age`, desde el golpe.
	func _pose_blaze(list: Array, place: Vector3, age: float, wide: float, high: float, size: float, step := 0.03, life := 0.62) -> void:
		for i in list.size():
			var u := clampf((age - step * i) / life, 0.0, 1.0)
			var a := i * 2.4
			list[i].visible = u > 0.0 and u < 1.0 and _alive() > 0.02
			list[i].position = place + Vector3(cos(a) * wide * (0.3 + u), 5 + high * u * (0.55 + 0.13 * (i % 5)), sin(a) * wide * (0.3 + u)) * S
			list[i].scale = Vector3.ONE * size * (0.5 + 1.0 * sqrt(u)) * maxf(1.0 - smoothstep(0.6, 1.0, u), 0.01)
			(list[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.20 + 0.62 * u)


	## Marco que ensancha y se apaga; `age` 0-1.
	func _ripple(item: MeshInstance3D, age: float, from: float, to: float, power_: float, high := 4.0) -> void:
		var u := 1.0 - pow(1.0 - clampf(age, 0.0, 1.0), 2.0)
		var w := lerpf(from, to, u)
		item.transform = Transform3D(Basis.from_scale(Vector3(w, 1, w)), Forge.place(_ground.x, _ground.y, high))
		Forge.dial(item, power_ * (1.0 - u) * _alive() if age > 0.0 and age < 1.0 and _end.y <= 0.0 else 0.0)


	func _way3() -> Vector3:
		return Vector3(_way.x, 0, _way.y)


	static func _square(x: Vector3, z: Vector3) -> Basis:
		z = z.normalized()
		x = (x - z * x.dot(z)).normalized()
		return Basis(x, z.cross(x), z)


class Tool extends Arm:
	## Cuerpo liso a lo largo de Z. Cada fila: [z, medio ancho, alto, bajo, altura del centro]; `box_`, 1 redondo, menos = mas cuadrado.
	func loft(rows: Array, sides := 24, box_ := 1.0) -> Mesh:
		return f._kept(["loft", rows, sides, box_], func() -> Mesh:
			var round_ := PackedVector2Array()
			for k in sides:
				var a := Vector2.from_angle(TAU * k / sides)
				round_.append(Vector2(signf(a.x) * pow(absf(a.x), box_), signf(a.y) * pow(absf(a.y), box_)))
			var points := PackedVector3Array()
			for r: Array in rows:
				var middle: float = r[4] if r.size() > 4 else 0.0
				for a: Vector2 in round_: points.append(Vector3(a.x * r[1], middle + a.y * (r[2] if a.y > 0.0 else r[3]), r[0]) * S)
			var normals := PackedVector3Array()
			var uvs := PackedVector2Array()
			var last := rows.size() - 1
			for i in rows.size():
				var here := i * sides
				var next := mini(i + 1, last) * sides
				var back := maxi(i - 1, 0) * sides
				for k in sides:
					var out := (points[here + (k + 1) % sides] - points[here + (k + sides - 1) % sides]).cross(points[next + k] - points[back + k])
					if out.length() < 0.0000001: out = Vector3(0, 0, -1.0 if i == 0 else 1.0)
					normals.append(out.normalized())
					uvs.append(Vector2(k / float(sides), i / float(last)))
			return woven(points, normals, uvs, sides))


	## Malla de aros seguidos, de `sides` puntos cada uno, cosidos con el siguiente.
	static func woven(points: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array, sides: int) -> ArrayMesh:
		var index := PackedInt32Array()
		for i in points.size() / sides - 1:
			var low := i * sides
			for k in sides:
				var m := (k + 1) % sides
				index.append_array([low + k, low + sides + k, low + sides + m, low + k, low + sides + m, low + m])
		var data := []
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX] = points
		data[Mesh.ARRAY_NORMAL] = normals
		data[Mesh.ARRAY_TEX_UV] = uvs
		data[Mesh.ARRAY_INDEX] = index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
		return mesh


	## Poligono de media luna: de `a` a `d` por fuera (tirador `b`) y de vuelta por dentro (tirador `c`).
	static func moon(a: Vector2, b: Vector2, d: Vector2, c: Vector2, e: Vector2, many := 14) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in many + 1:
			var u := i / float(many)
			out.append(a.lerp(b, u).lerp(b.lerp(d, u), u))
		for i in many:
			var u := i / float(many)
			out.append(d.lerp(c, u).lerp(c.lerp(e, u), u) if i > 0 else d.lerp(e, 0.02))
		out.append(e)
		return out


	static func poly(points: Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Array in points: out.append(Vector2(p[0], p[1]))
		return out


	## Igual, en espejo: x por `s`.
	static func half(points: Array, s: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Array in points: out.append(Vector2(p[0] * s, p[1]))
		return out


	func _side3() -> Vector3:
		return Vector3(_way.y, 0, -_way.x)


	static func curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: float) -> Vector3:
		return a.bezier_interpolate(b, c, d, u)


	## Mira a lo largo de `z`, con el lomo hacia `up`.
	static func look(z: Vector3, up := Vector3.UP) -> Basis:
		z = z.normalized()
		var x := up.cross(z)
		if x.length() < 0.01: x = Vector3.RIGHT
		x = x.normalized()
		return Basis(x, z.cross(x), z)

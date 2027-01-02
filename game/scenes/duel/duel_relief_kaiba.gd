extends Node2D
## Campos con relieve de Kaiba (Pen de Kaiba, K50; LauncherSettings.land_look): el terreno de una magia
## de campo es un paisaje en 3D bajo el marco de la mesa, y se queda ahi hasta que el campo se va.
##
## Cada campo son dos imagenes de assets/relief: la foto del paisaje, hecha en
## Blender con la camara del duelo, y un mapa con su altura. La foto se proyecta sobre la altura desde
## aquella camara (VIEW), asi que se ve igual que alli y, desde las demas, con su perspectiva.
## En MultiMesh de hexagonos ("hex") la misma foto y la misma altura dan la maqueta de Kaiba Corp.
##
## Lo propio de cada campo esta en su archivo, en lands_kaiba/ (ver land.gd); aqui, lo que comparten.
##
## Nada sube del borde de la mesa por delante de ella: el marco y las cartas se dibujan encima.

const PATH := "res://assets/relief/%s.webp"
const MAP_PATH := "res://assets/relief/%s_map.webp"
const WAVES := "res://assets/relief/waves.webp"
const CLOUDS := "res://assets/relief/clouds.webp"
const FieldVisual := preload("res://scenes/duel/duel_field_visual.gd")
const ModernField := preload("res://scenes/duel/duel_modern_field.gd")
## Los campos con paisaje: su nombre en duel_field_visual.gd y su archivo.
const LANDS := {
	"umi": preload("res://scenes/duel/lands_kaiba/umi.gd"),
	"water": preload("res://scenes/duel/lands_kaiba/umiiruka.gd"),
	"mori": preload("res://scenes/duel/lands_kaiba/forest.gd"),
	"sougen": preload("res://scenes/duel/lands_kaiba/sogen.gd"),
	"gaia": preload("res://scenes/duel/lands_kaiba/gaia_power.gd"),
	"burn": preload("res://scenes/duel/lands_kaiba/molten_destruction.gd"),
	"kouya": preload("res://scenes/duel/lands_kaiba/wasteland.gd"),
	"yama": preload("res://scenes/duel/lands_kaiba/mountain.gd"),
	"yami": preload("res://scenes/duel/lands_kaiba/yami.gd"),
	"dark": preload("res://scenes/duel/lands_kaiba/mystic_plasma_zone.gd"),
	"shine": preload("res://scenes/duel/lands_kaiba/luminous_spark.gd"),
	"desert": preload("res://scenes/duel/lands_kaiba/rising_air_current.gd"),
}
const TALLEST := 1200              # filas como mucho: en pantallas mayores se estira
const LAND := Rect2(-30, -190, 1080, 830)   # lo que abarcan la foto y el mapa, en la mesa
const LOW := -140.0                # altura de un cero del mapa, y lo que mide entero
const TALL := 300.0
const SEA := -30.0                 # nivel del agua
const HEX := 13.0                  # de un hexagono al siguiente
const CENTER := Vector2(525, 300)
## (x mesa, y mesa, altura, 1) -> (u*w, v*w, w) de la foto: la camara de Blender.
const VIEW := [Vector4(0.006728049753, -0.004256821688, -0.002869887649, 2.926207372891),
	Vector4(0.00000142858, 0.00850821866, -0.00743645327, 1.616604402784),
	Vector4(0.00000145794, -0.008290375597, -0.005591929035, 12.570603274199)]

## Todo se coloca con la perspectiva de DuelCamera: `to_screen` y `up`, sin camara propia.
const COMMON := """
uniform mat3 to_screen;
uniform vec3 up;
uniform vec3 eye;                  // de donde se mira; z = 0: en paralelo, con la camara plana
uniform float aspect = 0.95;
uniform sampler2D photo : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D map : filter_linear, repeat_disable;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds : filter_linear_mipmap, repeat_enable;
uniform sampler2D clouds_high : filter_linear_mipmap, repeat_enable;
uniform vec4 view_x;
uniform vec4 view_y;
uniform vec4 view_w;
uniform float t = 0.0;
uniform vec4 front = vec4(0.0);    // centro y radio de la onda que lo trae; w: 1 dentro, -1 fuera, 0 entero
uniform float deep = 0.8;          // luz bajo la mesa
uniform vec3 tone : source_color = vec3(1.0);
uniform vec4 blows[4];             // golpes en la mesa: centro, segundos que lleva y fuerza (0: ninguno)
uniform float surge = 0.0;         // un monstruo pesado acaba de caer: 1 y baja
vec3 ringed(vec2 p) {              // la onda de esos golpes: hacia donde empuja y cuanta hay
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		if (blows[i].w <= 0.0) continue;
		vec2 o = p - blows[i].xy;
		float r = length(o), d = r - blows[i].z * 360.0;
		float here = blows[i].w * exp(-pow(d / (d > 0.0 ? 20.0 : 52.0), 2.0)) * smoothstep(0.0, 0.08, blows[i].z) * exp(-blows[i].z * 0.8);
		sum += vec3(o / max(r, 1.0) * here, here);
	}
	return sum;
}
float cleared(vec2 p) {            // el circulo que esos golpes abren en la niebla; se cierra solo
	float most = 0.0;
	for (int i = 0; i < 4; i++) {
		if (blows[i].w <= 0.0) continue;
		float reach = 330.0 * (1.0 - exp(-blows[i].z * 2.6));
		most = max(most, blows[i].w * smoothstep(-70.0, 25.0, reach - distance(p, blows[i].xy)) * (1.0 - smoothstep(0.8, 2.3, blows[i].z)));
	}
	return most;
}
vec4 seen(vec3 p) {                // mesa -> espacio de la camara (90 grados)
	vec3 q = to_screen * vec3(p.xy, 1.0) + up * p.z;
	float far_ = eye.z > 0.0 ? q.z * eye.z * 0.01 / max(dot(vec3(to_screen[0].z, to_screen[1].z, to_screen[2].z), vec3(525.0, 300.0, 1.0)), 0.0001) : 10.0 - p.z * 0.01;
	vec2 at = q.xy / max(q.z, 0.0001);
	return vec4((at.x - 515.0) / 285.0 * aspect * far_, -(at.y - 300.0) / 300.0 * far_, -far_, 1.0);
}
vec2 fold(vec2 p) {                // mas alla de la foto, el terreno se repite en espejo
	vec2 lo = vec2(-26.0, -186.0), n = vec2(1072.0, 822.0);
	vec2 m = mod(p - lo, 2.0 * n);
	return lo + mix(m, 2.0 * n - m, step(n, m));
}
vec2 on_map(vec2 p) { return (p - vec2(-30.0, -190.0)) / vec2(1080.0, 830.0); }
float high(vec2 p) { return textureLod(map, on_map(p), 0.0).r * 300.0 - 140.0; }
vec2 on_photo(vec3 p) {
	vec4 q = vec4(p, 1.0);
	return vec2(dot(view_x, q), dot(view_y, q)) / dot(view_w, q);
}
float n(vec2 p) { return texture(noise, p / 256.0).r; }
float table_edge(vec2 p) {         // negativo debajo de la mesa
	vec2 d = abs(p - vec2(524.5, 301.5));
	return max(max(d.x - 272.0, d.y - 249.0), (d.x + d.y - 480.0) * 0.707);
}
vec2 level(vec3 p) { return p.xy - vec2(0.0, p.z * 0.75); }   // donde corta la vista el nivel cero
vec2 cloud(vec2 q, vec2 w) {       // luz y espesor de dos capas de cumulos que se adelantan una a otra
	vec2 one = (q - w) / 400.0, two = (q * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) - w * 1.7 * mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8))) / 270.0;
	vec2 a = vec2(texture(clouds, one).r, texture(clouds_high, one).r), b = vec2(texture(clouds, two).r, texture(clouds_high, two).r * 0.92);
	return mix(b, a, smoothstep(-0.10, 0.10, a.y - b.y));
}
float passed(vec2 p) { return front.w == 0.0 ? 900.0 : front.z - distance(p, front.xy); }
float hazy(vec2 p) { return smoothstep(-150.0, -520.0, p.y) * 0.85; }   // lo mas lejano
"""
const LANDSCAPE := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
%s
varying vec3 place;
varying vec2 real;
varying vec3 kind;
varying vec3 push;                 // ringed: la onda de un golpe
%s
void vertex() {
	real = VERTEX.xy;
	vec2 p = fold(real);
	kind = textureLod(map, on_map(p), 0.0).rgb;
	place = vec3(p, kind.r * 300.0 - 140.0);
	float grown = smoothstep(0.0, 170.0, passed(real));
	float h = place.z * (front.w > 0.0 ? grown + 0.3 * sin(grown * PI) * (1.0 - grown) : 1.0);   // nace a ras de mesa
	push = ringed(real);
	VERTEX = seen(vec3(real, h) + sway(place, kind)).xyz;
}
void fragment() {
	float d = passed(real);
	if (front.w * d < 0.0) discard;
	vec3 k = texture(map, on_map(place.xy)).rgb;
	vec3 c = alive(place, k) * (1.0 + 0.45 * push.z);
	float under = smoothstep(4.0, -6.0, table_edge(real));
	c *= mix(1.0, deep, under);
	c = mix(c, haze, hazy(real));
	if (front.w > 0.0) c += tone * smoothstep(46.0, 0.0, d) * 1.1;
	ALBEDO = c;
}
"""
## El agua de Umi y Umiiruka: olas que encajan en los cuatro lados y en el tiempo (waves.webp).
const WATER := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
%s
uniform sampler2DArray waves : filter_linear_mipmap, repeat_enable;   // altura y pendientes
uniform float swell = 15.0;
uniform float storm = 0.0;
uniform float flash = 0.0;
uniform float turned = 0.0;        // vueltas de mas que lleva el remolino
uniform vec3 abyss : source_color;
uniform vec3 body : source_color;
uniform vec3 crest : source_color;
uniform vec3 sky_top : source_color;
uniform vec3 sky_low : source_color;
uniform vec3 sun_tone : source_color;
const vec3 SUN = vec3(-0.567, -0.547, 0.616);
const vec2 EYE = vec2(880.0, 24.0);   // centro del remolino de Umiiruka
varying vec2 real;
varying float lift;
varying vec3 push;
vec3 wave(vec2 p, float size, float pace, float shift) {
	float f = mod(t * pace * 5.0 + shift, 32.0);
	float i = floor(f);
	vec2 uv = p / size;
	return mix(textureLod(waves, vec3(uv, i), 0.0).rgb, textureLod(waves, vec3(uv, mod(i + 1.0, 32.0)), 0.0).rgb, f - i) * 2.0 - 1.0;
}
vec3 wave_soft(vec2 p, float size, float pace, float shift) {
	float f = mod(t * pace * 5.0 + shift, 32.0);
	float i = floor(f);
	vec2 uv = p / size;
	return mix(texture(waves, vec3(uv, i)).rgb, texture(waves, vec3(uv, mod(i + 1.0, 32.0))).rgb, f - i) * 2.0 - 1.0;
}
float pit(float r) { return -74.0 * storm * (1.0 + 0.08 * surge) / (1.0 + pow(r / (40.0 + 26.0 * surge), 2.0)); }
vec2 spun(vec2 p, float turn) { vec2 o = p - EYE; float a = turn * 260.0 / (length(o) + 34.0); return EYE + mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * o; }
void vertex() {
	real = VERTEX.xy;
	float calm = mix(0.55, 1.0, smoothstep(-6.0, 90.0, table_edge(real)));
	float round_ = storm * smoothstep(170.0, 40.0, distance(real, EYE));
	lift = (wave(real, 330.0, 1.0, 0.0).r + 0.35 * wave(real.yx + 77.0, 190.0, 1.3, 9.0).r) * mix(1.0, 0.35, round_);
	push = ringed(real);
	lift += push.z * 1.9;
	float grown = front.w > 0.0 ? smoothstep(0.0, 120.0, passed(real)) : 1.0;
	float h = (-30.0 + lift * swell * calm + pit(distance(real, EYE))) * grown;
	VERTEX = seen(vec3(real, h)).xyz;
}
void fragment() {
	float d = passed(real);
	if (front.w * d < 0.0) discard;
	vec2 p = real;
	float r = distance(p, EYE);
	float round_ = storm * smoothstep(210.0, 60.0, r);
	float s = fract(t * 0.16 + turned), s2 = fract(t * 0.16 + turned + 0.5), m = abs(s * 2.0 - 1.0);
	vec3 a = wave_soft(p, 330.0, 1.0, 0.0) + 0.35 * wave_soft(p.yx + 77.0, 190.0, 1.3, 9.0).rbg;
	vec3 fine = wave_soft(p + 31.0, 118.0, 1.5, 3.0);
	vec3 tiny = wave_soft(p * vec2(0.9, 1.1) + 11.0, 47.0, 2.2, 14.0);
	if (round_ > 0.0) {
		vec2 q = spun(p, s * 1.6), q2 = spun(p, s2 * 1.6);
		a = mix(a, mix(wave_soft(q, 210.0, 1.0, 0.0), wave_soft(q2, 210.0, 1.0, 0.0), m), round_);
		fine = mix(fine, mix(wave_soft(q, 84.0, 1.5, 3.0), wave_soft(q2, 84.0, 1.5, 3.0), m), round_);
	}
	vec2 o = (p - EYE) / max(r, 1.0);
	float fall = storm * 74.0 * 2.0 * (r / 1600.0) / pow(1.0 + r * r / 1600.0, 2.0);
	vec2 slope = a.gb * 0.34 * (swell / 15.0) + fine.gb * 0.24 + tiny.gb * 0.16 + o * fall - push.xy * 0.9;
	vec3 normal = normalize(vec3(-slope, 1.0));
	vec3 look = normalize(eye.z > 0.0 ? eye - vec3(p, -30.0) : vec3(0.0, 0.72, 1.0));
	float bare = 1.0 - max(dot(normal, look), 0.0);
	float fresnel = 0.02 + 0.98 * pow(bare, 5.0);
	vec3 back = reflect(-look, normal);
	float puff = n(back.xy * 190.0 + vec2(t * 2.0, 40.0));
	vec3 sky = mix(sky_low, sky_top, smoothstep(0.15, 0.95, back.z)) * (0.72 + 0.65 * smoothstep(0.35, 0.75, puff));
	vec3 k = texture(map, on_map(fold(p))).rgb;
	float shade = k.b;
	float tall = lift * 0.5 + 0.5 + (fine.r + tiny.r * 0.5) * 0.10;
	vec3 c = mix(abyss, body, smoothstep(0.28, 0.78, tall + slope.y * 0.5));
	c += crest * smoothstep(0.62, 1.05, tall) * (0.35 + 0.65 * max(dot(normal.xy, -SUN.xy), 0.0) * 2.0);
	c *= mix(0.60, 1.0, shade);
	c = mix(c, sky * mix(0.66, 1.0, shade), clamp(fresnel * 2.4, 0.0, 1.0));
	float glint = max(dot(back, SUN), 0.0);
	c += sun_tone * (pow(glint, 420.0) * 5.0 + pow(glint, 46.0) * 0.16) * shade;
	// Espuma: en las crestas, contra las rocas y contra el canto de la mesa.
	float grain = n(p * 7.0 + fine.gb * 9.0) * 0.55 + n(p * 17.0 - t * 2.0) * 0.45;
	float lace = smoothstep(0.50, 0.30, abs(n(p * 4.4 + a.gb * 14.0 + vec2(t * 1.4, 0.0)) - 0.5) * 8.0);
	float top = smoothstep(0.66, 1.02, tall + (grain - 0.5) * 0.35 + storm * 0.10);
	float edge = table_edge(p);
	float rim = smoothstep(13.0, 1.0, edge + (fine.r + lift * 1.4) * 9.0 + (grain - 0.5) * 16.0) * smoothstep(-20.0, -3.0, edge) * (0.45 + 0.55 * lace);
	float shore = smoothstep(0.34, 0.95, k.g * (1.0 + push.z * 1.2) + (lift * 0.5 + fine.r * 0.4) * 0.34);
	float trail = 0.0;
	if (round_ > 0.0) {
		float turn = atan(o.y, o.x);
		trail = round_ * smoothstep(0.35, 1.0, sin(turn * 3.0 + log(max(r, 4.0)) * 7.5 + t * 2.4 + turned * 15.0) * 0.5 + 0.5 + (grain - 0.5) * 0.9) * smoothstep(12.0, 40.0, r);
	}
	lace = max(lace, push.z * 0.6);
	top = max(top, smoothstep(0.30, 0.85, push.z * (0.55 + grain)));
	float foam = max(max(top * smoothstep(0.34, 0.62, grain + lace * 0.25), max(rim, shore) * smoothstep(0.32, 0.64, grain + 0.08)), max(lace * 0.20 * smoothstep(0.42, 0.8, tall), trail * 0.70 * smoothstep(0.22, 0.72, grain + 0.1)));
	c = mix(c, mix(vec3(0.74, 0.86, 0.90), vec3(0.50, 0.58, 0.60), storm) * mix(0.50, 1.0, shade), clamp(foam, 0.0, 0.94));
	c *= 1.0 + flash * 1.5;
	c *= mix(1.0, deep, smoothstep(4.0, -6.0, edge));
	c = mix(c, mix(vec3(0.30, 0.50, 0.68), vec3(0.13, 0.18, 0.21), storm), hazy(real));
	if (front.w > 0.0) c += tone * smoothstep(40.0, 0.0, d) * 0.9;
	ALBEDO = c;
}
"""
## La maqueta de hexagonos: cada pieza toma altura y color de su sitio.
const PRISMS := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
%s
uniform sampler2DArray waves : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.0;
uniform float storm = 0.0;
uniform vec3 abyss : source_color;
uniform vec3 body : source_color;
uniform vec3 crest : source_color;
uniform vec3 mist : source_color;
uniform vec3 fire : source_color = vec3(0.0);   // lava, plasma o savia: piezas encendidas
uniform float heat = 0.0;
uniform vec2 mist_at = vec2(-999.0, -1000.0);   // altura a la que empieza y a la que tapa
varying vec3 color_;
varying vec3 warm;
varying float drop;
varying float rim;                 // en la cara de arriba, hacia que lado cae
varying float facing;
varying vec2 real;
varying float pulse;
varying float top_;
varying float passed_;
float tide(vec2 p) {
	float f = mod(t * 5.0, 32.0);
	float i = floor(f);
	return mix(textureLod(waves, vec3(p / 330.0, i), 0.0).r, textureLod(waves, vec3(p / 330.0, mod(i + 1.0, 32.0)), 0.0).r, f - i) * 2.0 - 1.0;
}
void vertex() {
	vec2 spot = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	vec2 p = fold(spot);
	float h = 0.0;
	for (int i = 0; i < 6; i++) h = max(h, high(p + vec2(cos(float(i) * 1.047), sin(float(i) * 1.047)) * 3.5) + 140.0);
	h = mix(h, high(p) + 140.0, 0.5) - 140.0;
	vec3 look = textureLod(photo, on_photo(vec3(p, h)), 3.0).rgb;
	vec3 k = textureLod(map, on_map(p), 1.0).rgb;
	float flow = textureLod(noise, (p * 2.2 + vec2(t * 9.0, t * 6.0)) / 256.0, 0.0).r;
	float lit_ = heat * smoothstep(0.10, 0.75, k.g);
	warm = (fire * (0.35 + 1.5 * flow) + vec3(1.0, 0.8, 0.45) * fire * smoothstep(0.5, 0.75, flow) * 0.6) * lit_;
	if (wet > 0.0 && h < -32.0) {
		float w = tide(spot);
		float r = distance(spot, vec2(880.0, 24.0));
		h = -30.0 + w * 17.0 - 74.0 * storm / (1.0 + pow(r / 40.0, 2.0));
		look = mix(abyss, body, smoothstep(-0.55, 0.45, w)) * 1.5 + crest * smoothstep(0.25, 0.85, w) * 1.2 + vec3(0.5, 0.62, 0.66) * max(smoothstep(0.62, 0.95, w), smoothstep(0.45, 0.95, k.g + w * 0.2) * 0.8);
		look *= mix(0.55, 1.0, k.b);
	}
	float seed_ = fract(sin(dot(floor(spot), vec2(12.99, 78.23))) * 43758.5);
	float edge = table_edge(spot);
	float free_ = smoothstep(4.0, 90.0, edge);
	// Respiran por zonas y cada poco sale una onda de la carta de campo.
	float ring = distance(spot, vec2(290.0, 360.0)) - mod(t * 150.0, 1900.0);
	pulse = exp(-pow(ring / (ring > 0.0 ? 16.0 : 56.0), 2.0)) + ringed(spot).z * 1.5;
	h = round(h / 3.0) * 3.0;
	h += (sin(spot.x * 0.019 + t * 1.5 + sin(spot.y * 0.013 + t * 0.7)) * cos(spot.y * 0.016 - t * 1.1)) * (2.0 + 9.0 * free_) * (1.0 - wet) + pulse * (4.0 + 24.0 * free_);
	h = min(h, mix(-8.0, 400.0, smoothstep(-4.0, 30.0, edge)));
	passed_ = passed(spot);
	float grown = front.w > 0.0 ? smoothstep(0.0, 130.0, passed_) : 1.0;
	h *= grown + 0.4 * sin(grown * PI) * (1.0 - grown);
	// Metal: algo del color del terreno y un fondo de acero.
	float grey = dot(look, vec3(0.30, 0.55, 0.15));
	color_ = mix(vec3(0.80, 0.94, 1.12) * grey, look, 0.74) * (0.66 + 0.26 * seed_) * (1.0 - 0.88 * lit_ * step(0.5, heat));
	top_ = h;
	rim = UV.x;
	facing = UV.y;                     // 2 arriba; 1-1,49 el bisel y 0-1 un lado, segun les da el sol
	drop = VERTEX.z < -0.5 ? 0.0 : 1.0;
	vec3 at = vec3(spot + VERTEX.xy, VERTEX.z < -0.5 ? h - 130.0 : h + VERTEX.z);
	drop = at.z;
	real = spot;
	VERTEX = seen(at).xyz;
}
void fragment() {
	if (front.w * passed_ < 0.0) discard;
	vec3 c;
	float below = top_ - drop;
	if (facing > 1.5) c = color_ * (1.0 + 0.16 * rim) + warm;
	else if (facing > 1.0) {       // bisel: solo brilla el canto que mira al sol
		float lit = (facing - 1.0) / 0.49;
		c = color_ * mix(0.35, 1.75, lit * lit) + warm * 0.8 + vec3(0.05, 0.06, 0.07) * lit * lit * lit + tone * 0.45 * pulse;
	} else {
		c = color_ * (0.13 + 0.46 * facing * facing) * exp(-below * 0.024);
		c += warm * 0.9 * exp(-below * 0.06);
		c += tone * smoothstep(1.4, 0.0, abs(below - 5.5)) * (0.07 + 0.9 * pulse);
	}
	c += tone * pulse * 0.16;
	float fog = smoothstep(mist_at.x, mist_at.y, drop + (n(real * 1.2 - vec2(t * 9.0, 0.0)) - 0.5) * 90.0);
	c = mix(c, mist * (0.15 + 1.5 * n(real * 1.5 - vec2(t * 12.0, 30.0))), fog * 0.80);
	c *= mix(1.0, deep, smoothstep(4.0, -6.0, table_edge(real)));
	c = mix(c, c * 0.25 + tone * 0.02, hazy(real));
	if (front.w > 0.0) c += tone * smoothstep(60.0, 0.0, passed_) * 0.9;
	ALBEDO = c;
}
"""
## Lo que flota: brasas, polen, hojas, nieve, polvo, lluvia o haces de luz. Solo se ve donde no hay mesa.
const MOTES := """
shader_type spatial;
render_mode %s, unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform vec3 speed;                // por segundo, en la mesa y hacia arriba
uniform vec2 heights = vec2(-60.0, 90.0);
uniform float size = 1.6;
uniform vec3 streak = vec3(0.0);   // lo que se alarga
uniform float swing = 0.0;
uniform float blink = 0.0;
uniform float whirl = 0.0;         // giran alrededor de la mesa
uniform vec3 one : source_color;
uniform vec3 two : source_color;
uniform float power = 1.0;
varying vec4 ink;
varying vec2 at;
varying float soft;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	float span = heights.y - heights.x;
	vec3 p = vec3(-60.0 + 1170.0 * s.x, -210.0 + 830.0 * s.y, heights.x + span * s.z);
	float pace = 0.65 + 0.7 * s.w;
	p += speed * t * pace;
	p.x = -60.0 + mod(p.x + 60.0, 1170.0);
	p.y = -210.0 + mod(p.y + 210.0, 830.0);
	p.z = heights.x + mod(p.z - heights.x, span);
	float life = (p.z - heights.x) / span;
	p.xy += vec2(sin(t * (0.7 + s.w) + s.x * 40.0), cos(t * (0.5 + s.z) + s.y * 40.0)) * swing;
	vec3 line = streak;
	if (whirl > 0.0) {
		float a = s.x * TAU + t * whirl * pace, r = 300.0 + 260.0 * s.y;
		p.xy = vec2(525.0, 260.0) + vec2(cos(a), sin(a) * 0.85) * r;
		p.z = heights.x + span * fract(s.z + t * 0.11 * pace);
		line = vec3(-sin(a), cos(a) * 0.85, 0.16) * length(streak);
	}
	float alpha = smoothstep(0.0, 0.12, life) * smoothstep(1.0, 0.72, life);
	alpha *= mix(1.0, pow(0.5 + 0.5 * sin(t * (1.5 + 3.0 * s.w) + s.z * 60.0), 3.0), blink);
	alpha *= front.w == 0.0 ? 1.0 : step(0.0, front.w * (passed(p.xy) - 60.0));
	vec3 q = to_screen * vec3(p.xy, 1.0) + up * p.z;
	vec3 e = to_screen * vec3(p.xy + line.xy, 1.0) + up * (p.z + line.z);
	vec2 a0 = q.xy / q.z, a1 = e.xy / e.z;
	vec2 along = a1 - a0;
	float long_ = length(along);
	along = long_ > 0.01 ? along / long_ : vec2(1.0, 0.0);
	float w = size * (0.6 + 0.8 * s.w);
	vec2 dot_ = mix(a0, a1, VERTEX.x * 0.5 + 0.5) + along * VERTEX.x * w + vec2(-along.y, along.x) * VERTEX.y * w;
	vec4 base = seen(p);
	VERTEX = vec3((dot_.x - 515.0) / 285.0 * aspect * -base.z, -(dot_.y - 300.0) / 300.0 * -base.z, base.z);
	at = UV * 2.0 - 1.0;
	soft = long_;
	ink = vec4(mix(one, two, s.w), alpha * power);
}
void fragment() {
	float r = soft > size * 2.0 ? abs(at.y) : length(at);
	float end_ = soft > size * 2.0 ? smoothstep(1.0, 0.2, abs(at.x)) : 1.0;
	ALBEDO = ink.rgb;
	ALPHA = clamp(pow(max(1.0 - r, 0.0), 1.6) * end_ * ink.a * 1.6, 0.0, 1.0);
}
"""
const NO_BLOWS: PackedVector4Array = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
const QUIET := 0.4                 # paso del movimiento mientras hay un ataque o un efecto

static var _on := false            # hay uno en la mesa
static var _open := {}             # terreno -> [foto, mapa]
static var _loading := {}          # terreno -> Thread
static var _shared := {}           # texturas y shaders que valen para todos
static var _raw := {}              # imagenes de _prepare que aun no son texturas
static var _warming: Thread

var field: Node2D                  # duel_field_visual.gd
var blows := PackedVector4Array()   # golpes en la mesa (duel_relief_alive_kaiba.gd); vacio: nada que mover
var surge := 0.0
var hurt := 0.0                    # cuanto daño tiene la mesa, 0-1
var table: ShaderMaterial           # el de la mesa inclinada (DuelCamera.field_material)
var visual: Node                   # DuelPresentation: con un efecto en marcha, el campo se calma
var look := "natural"              # "natural" o "hex"
var moves := true                  # LauncherSettings.field_ambient
var _port := SubViewport.new()
var _screen := TextureRect.new()
var _lands := {}                   # terreno -> {node, paints}
var _made := {}                    # terreno -> su archivo de lands_kaiba/, ya en marcha
var _time := 0.0
var _pace := 1.0
var _style := {}
var _wait := 0.0
var _cold := []                    # shaders por preparar: ver _warm_up
var _spare: GeometryInstance3D
var _rng := RandomNumberGenerator.new()


## Si ese terreno tiene paisaje.
static func has(terrain: String) -> bool:
	return LANDS.has(terrain)


func land(terrain: String) -> RefCounted:
	if not _made.has(terrain):
		_made[terrain] = LANDS[terrain].new()
		_made[terrain].terrain = terrain
	return _made[terrain]


func _init(how := "natural", alive := true) -> void:
	name = "Relief"
	look = how
	moves = alive
	_port.own_world_3d = true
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
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color.BLACK
	_port.add_child(air)
	_screen.position = DuelCamera.FIELD.position
	_screen.size = DuelCamera.FIELD.size
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.texture = _port.get_texture()
	_screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_screen.stretch_mode = TextureRect.STRETCH_SCALE
	_screen.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(_screen)
	visible = false
	_cold = _codes()


func _enter_tree() -> void:
	_on = true
	if _warming == null and _raw.is_empty() and not _shared.has("noise"):
		_warming = Thread.new()
		if _warming.start(_prepare) != OK: _warming = null


func _exit_tree() -> void:
	_on = false
	for thread: Thread in _loading.values(): thread.wait_to_finish()
	if _warming != null: _raw = _warming.wait_to_finish()
	_warming = null
	_loading.clear()
	_open.clear()


# --- imagenes ----------------------------------------------------------------------------------

static func _read(terrain: String) -> Array:
	var result := []
	for file: String in [PATH % terrain, MAP_PATH % terrain]:
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(file)) != OK: return []
		image.generate_mipmaps()
		result.append(image)
	return result


## Empieza a abrir un paisaje sin parar el duelo.
static func request(terrain: String) -> void:
	if not _on or not has(terrain) or _open.has(terrain) or _loading.has(terrain) or not FileAccess.file_exists(PATH % terrain): return
	var thread := Thread.new()
	if thread.start(_read.bind(terrain)) == OK: _loading[terrain] = thread


static func _pictures(terrain: String) -> Array:
	if not _open.has(terrain):
		var images: Array
		if _loading.has(terrain):
			images = _loading[terrain].wait_to_finish()
			_loading.erase(terrain)
		else: images = _read(terrain)
		if images.is_empty():
			push_error("No se pudo cargar el relieve de %s" % terrain)
			return []
		_open[terrain] = images.map(func(image: Image) -> Texture2D: return ImageTexture.create_from_image(image))
	return _open[terrain]


## Lo que comparten los campos: ruido, nubes (clouds.webp: arriba su luz y abajo su altura; se repiten) y
## olas (waves.webp: 32 fotogramas de 256 en ocho columnas; tres bloques: altura y las dos pendientes).
## Tarda casi un segundo, asi que se prepara en un hilo nada mas poner la mesa.
static func _prepare() -> Dictionary:
	var maker := FastNoiseLite.new()
	maker.noise_type = FastNoiseLite.TYPE_PERLIN
	maker.frequency = 0.018
	maker.fractal_octaves = 4
	var result := {"noise": [maker.get_seamless_image(256, 256)], "waves": []}
	var sheet := Image.new()
	sheet.load_webp_from_buffer(FileAccess.get_file_as_bytes(CLOUDS))
	sheet.convert(Image.FORMAT_L8)
	result["clouds"] = [sheet.get_region(Rect2i(0, 0, 768, 768))]
	result["clouds_high"] = [sheet.get_region(Rect2i(0, 768, 768, 768))]
	sheet = Image.new()
	sheet.load_webp_from_buffer(FileAccess.get_file_as_bytes(WAVES))
	sheet.convert(Image.FORMAT_L8)
	var bytes := sheet.get_data()
	for i in 32:
		var data := PackedByteArray()
		data.resize(256 * 256 * 3)
		var q := 0
		for v in 256:
			var at := (i / 8 * 256 + v) * 2048 + i % 8 * 256
			for u in range(at, at + 256):
				data[q] = bytes[u]
				data[q + 1] = bytes[u + 2097152]
				data[q + 2] = bytes[u + 4194304]
				q += 3
		result["waves"].append(Image.create_from_data(256, 256, false, Image.FORMAT_RGB8, data))
	for images: Array in result.values():
		for image: Image in images: image.generate_mipmaps()
	return result


static func _common(what: String) -> Texture:
	if _warming != null:
		_raw = _warming.wait_to_finish()
		_warming = null
	if _raw.is_empty() and not _shared.has(what): _raw = _prepare()
	if not _shared.has(what):
		if what == "waves":
			var layers: Array[Image] = []
			layers.assign(_raw[what])
			_shared[what] = Texture2DArray.new()
			_shared[what].create_from_images(layers)
		else: _shared[what] = ImageTexture.create_from_image(_raw[what][0])
		_raw.erase(what)
	return _shared[what]


# --- piezas ------------------------------------------------------------------------------------

func _paint(code: String, values := {}) -> ShaderMaterial:
	if not _shared.has(code):
		_shared[code] = Shader.new()
		_shared[code].code = code
	var paint := ShaderMaterial.new()
	paint.shader = _shared[code]
	for key: String in values: paint.set_shader_parameter(key, values[key])
	return paint


## Cuanta mesa enseña la camara, con margen.
func _reach() -> Rect2:
	var h: Basis = _style["to_screen"]
	var result := Rect2(CENTER, Vector2.ZERO)
	for z: float in [0.0, LOW]:
		var back := Basis(h.x, h.y, h.z + _style["up"] * z).inverse()
		for corner: Vector2 in [Vector2(230, 0), Vector2(800, 0), Vector2(800, 600), Vector2(230, 600)]:
			var q := back * Vector3(corner.x, corner.y, 1.0)
			if q.z > 0.00001: result = result.expand(Vector2(q.x, q.y) / q.z)
	return result.grow(40.0).intersection(Rect2(-700, -1000, 2450, 1900))


## Hoja plana que los shaders levantan: VERTEX.xy es el punto de la mesa.
func _grid(step: float) -> PlaneMesh:
	var key := "grid %s" % step
	if not _style.has(key):
		var area := _reach()
		step = maxf(step, sqrt(area.get_area() / 220000.0))
		var sheet := PlaneMesh.new()
		sheet.orientation = PlaneMesh.FACE_Z
		sheet.size = area.size
		sheet.center_offset = Vector3(area.get_center().x, area.get_center().y, 0)
		sheet.subdivide_width = int(area.size.x / step)
		sheet.subdivide_depth = int(area.size.y / step)
		_style[key] = sheet
	return _style[key]


func _put(node: GeometryInstance3D, paint: ShaderMaterial, parent: Node) -> void:
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -3000.0, Vector3.ONE * 6000.0)
	parent.add_child(node)


func _build(terrain: String) -> Dictionary:
	var own := land(terrain)
	var common := {"noise": _common("noise"), "view_x": VIEW[0], "view_y": VIEW[1], "view_w": VIEW[2],
		"to_screen": _style["to_screen"], "up": _style["up"], "eye": _style["eye"], "aspect": DuelCamera.FIELD.size.x / DuelCamera.FIELD.size.y,
		"tone": own.tone, "deep": own.deep}
	if own.life != "":
		var pictures := _pictures(terrain)
		if pictures.is_empty(): return {}
		common.merge({"photo": pictures[0], "map": pictures[1]})
	if own.sky: common.merge({"clouds": _common("clouds"), "clouds_high": _common("clouds_high")})
	var root := Node3D.new()
	_port.add_child(root)
	return {"node": root, "paints": own.build(self, root, common)}


## La foto de un campo levantada con su mapa, y su agua; o la maqueta de hexagonos.
func landscape(own: RefCounted, root: Node3D, common: Dictionary) -> Array:
	var paints := []
	var sea: Dictionary = own.sea
	if look == "hex":
		var extra := {"waves": _common("waves"), "wet": 0.0 if sea.is_empty() else 1.0}
		for key: String in ["storm", "abyss", "body", "crest"]:
			if sea.has(key): extra[key] = sea[key]
		if not own.fire.is_empty(): extra.merge({"fire": own.fire[0], "heat": own.fire[1]})
		if not own.mist.is_empty(): extra.merge({"mist": own.mist[0], "mist_at": own.mist[1]})
		paints.append(_paint(PRISMS % COMMON, common.merged(extra)))
		_put(_prisms(), paints[-1], root)
		return paints
	paints.append(_paint(LANDSCAPE % [COMMON, own.life], common))
	var ground := MeshInstance3D.new()
	ground.mesh = _grid(3.6)
	_put(ground, paints[-1], root)
	if not sea.is_empty():
		paints.append(_paint(WATER % COMMON, common.merged(sea).merged({"waves": _common("waves")})))
		var water := MeshInstance3D.new()
		water.mesh = _grid(5.0)
		_put(water, paints[-1], root)
	return paints


func landscape_codes(own: RefCounted) -> Array:
	return [PRISMS % COMMON] if look == "hex" else [LANDSCAPE % [COMMON, own.life]] + ([WATER % COMMON] if not own.sea.is_empty() else [])


## Lo que flota alrededor de la mesa; nada con el ambiente del campo apagado.
func adrift(motes: Array, root: Node3D, common: Dictionary) -> Array:
	var paints := []
	if not moves: return paints
	for some: Dictionary in motes:
		var values := common.duplicate()
		for key: String in some:
			if key not in ["many", "add"]: values[key] = some[key]
		paints.append(_paint(MOTES % ["blend_add" if some.get("add", false) else "blend_mix", COMMON], values))
		_put(_swarm(int(some["many"])), paints[-1], root)
	return paints


func _swarm(many: int) -> MultiMeshInstance3D:
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	flock.mesh = quad
	flock.instance_count = many
	_rng.seed = many * 7 + 3
	for i in many:
		flock.set_instance_transform(i, Transform3D.IDENTITY)
		flock.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var result := MultiMeshInstance3D.new()
	result.multimesh = flock
	return result


## Prisma de seis lados: cara de arriba (UV.y 2), bisel (1-1,49) y lados (0-1), segun les da el sol.
func _prism() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var around := func(i: int, r: float, z: float) -> Vector3: return Vector3(cos(PI / 3.0 * i + PI / 6.0) * r, sin(PI / 3.0 * i + PI / 6.0) * r, z)
	var sun := Vector2(-0.72, -0.69)
	var add := func(points: Array, uv: Vector2) -> void:
		for p: Vector3 in points:
			tool.set_uv(Vector2(Vector2(p.x, p.y).dot(sun) / HEX * 2.0, uv.y))
			tool.add_vertex(p)
	var wide := HEX / sqrt(3.0) - 0.35
	for i in 6:
		var a: Vector3 = around.call(i, wide, -1.2)
		var b: Vector3 = around.call(i + 1, wide, -1.2)
		var c: Vector3 = around.call(i, wide - 0.75, 0.0)
		var d: Vector3 = around.call(i + 1, wide - 0.75, 0.0)
		add.call([Vector3.ZERO, c, d], Vector2(0, 2))
		# El sol entra por la izquierda del fondo.
		var way := Vector2(cos(PI / 3.0 * (i + 1)), sin(PI / 3.0 * (i + 1)))
		var lit := clampf(0.5 + 0.5 * way.dot(sun), 0.0, 0.99)
		add.call([c, a, b, c, b, d], Vector2(0, 1.005 + 0.48 * lit))
		var a2 := Vector3(a.x, a.y, 0)
		var low_a := Vector3(a.x, a.y, -9)
		var low_b := Vector3(b.x, b.y, -9)
		a2.z = -1.2
		add.call([a2, low_a, low_b, a2, low_b, b], Vector2(0, lit))
	return tool.commit()


func _prisms() -> MultiMeshInstance3D:
	var area := _reach()
	var down := HEX * sqrt(3.0) / 2.0
	var wide := ceili(area.size.x / HEX) + 1
	var tall := ceili(area.size.y / down) + 1
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.mesh = _prism()
	flock.instance_count = wide * tall
	for y in tall:
		for x in wide:
			flock.set_instance_transform(y * wide + x, Transform3D(Basis.IDENTITY, Vector3(area.position.x + (x + 0.5 * (y % 2)) * HEX, area.position.y + y * down, 0)))
	var result := MultiMeshInstance3D.new()
	result.multimesh = flock
	return result


# --- en marcha ---------------------------------------------------------------------------------

func _aim() -> void:
	var h: Basis = DuelCamera.style["to_screen"] if DuelCamera.enabled() else Basis.IDENTITY
	var up: Vector3 = DuelCamera.style["up"] if DuelCamera.enabled() else Vector3(0, -0.72, 0)
	var eye := Vector3.ZERO
	if absf(up.z) > 1e-9: eye = Basis(h.x, h.y, up).inverse() * -h.z
	_style = {"to_screen": h, "up": up, "eye": eye}


func _fit() -> void:
	var rows := minf(600.0 * absf(get_viewport().get_screen_transform().get_scale().y * get_global_transform_with_canvas().get_scale().y), TALLEST)
	var size := Vector2i(int(rows * 0.95), int(rows)).max(Vector2i(285, 300))
	if _port.size != size: _port.size = size


func _process(delta: float) -> void:
	if field == null: return
	var now: int = field.current_terrain
	var next: int = field.target_terrain
	var wanted := {}
	var reach := Vector4.ZERO
	var from: String = FieldVisual.NAMES[now] if now >= 0 and now < FieldVisual.NAMES.size() else ""
	var to: String = FieldVisual.NAMES[next] if next >= 0 and next < FieldVisual.NAMES.size() else ""
	if now == next:
		if has(from): wanted[from] = Vector4.ZERO
	else:
		request(to)
		var wave: Vector4 = field.wave()
		# La mesa se descubre hasta su borde; el paisaje llega mas lejos en el mismo tiempo.
		wave.z += maxf(wave.z - Vector2(wave.x, wave.y).distance_to(CENTER) - 150.0, 0.0) * 2.0
		if has(from): wanted[from] = Vector4(wave.x, wave.y, wave.z, -1.0) if has(to) else Vector4.ZERO
		if has(to) and (wave.z > 0.0 or not has(from)): wanted[to] = Vector4(wave.x, wave.y, wave.z, 1.0) if wave.w > 0.0 or has(from) else Vector4.ZERO
		if has(to) and not has(from) and wave.w > 0.0: reach = wanted[to]
	if table != null:
		table.set_shader_parameter("front", reach)
		if reach.w > 0.0: table.set_shader_parameter("before", field.texture_for(field._game, now))
		var stain := Color(0, 0, 0, 0)
		for key: String in wanted:
			if land(key).stain.a <= 0.0: continue
			stain = land(key).stain
			var gone := leaving()
			table.set_shader_parameter("stained", wanted[key] if gone.z < 0.0 else Vector4(gone.x, gone.y, gone.z, -1.0))
		table.set_shader_parameter("stain", stain)
	for key: String in _lands.keys():
		if not wanted.has(key):
			if not _lands[key].is_empty(): _lands[key]["node"].queue_free()
			_lands.erase(key)
			_open.erase(key)
	visible = not wanted.is_empty()
	if _style.is_empty(): _aim()
	if not visible:
		_warm_up()
		return
	_fit()
	var busy: bool = visual != null and visual.busy()
	_pace = move_toward(_pace, QUIET if busy else 1.0, delta * 2.0)
	if moves: _time += delta * _pace
	var stirred := not blows.is_empty() or surge > 0.0
	for key: String in wanted:
		if not _lands.has(key):
			if now != next and field.wave().z <= 0.0 and (_loading.has(key) and _loading[key].is_alive() or _warming != null and _warming.is_alive()): continue
			_lands[key] = _build(key)
		if _lands[key].is_empty(): continue
		for paint: ShaderMaterial in _lands[key]["paints"]:
			paint.set_shader_parameter("t", _time)
			paint.set_shader_parameter("front", wanted[key])
			if stirred or _port.get_meta("stirred", false):
				paint.set_shader_parameter("blows", blows if stirred else NO_BLOWS)
				paint.set_shader_parameter("surge", surge)
		land(key).stir(self, _lands[key]["paints"], delta)
	# Quieto basta una foto; en marcha, sesenta por segundo como mucho.
	if _spare != null:
		_spare.queue_free()
		_spare = null
	_wait -= delta
	if _wait <= 0.0 and (moves or stirred or _port.get_meta("stirred", false) or now != next or _port.render_target_update_mode == SubViewport.UPDATE_DISABLED or _port.get_meta("size", Vector2i.ZERO) != _port.size or _port.get_meta("lands", []) != wanted.keys() or _port.get_meta("moving", false)):
		_wait = maxf(_wait + 1.0 / 62.0, 0.0)
		_port.render_target_update_mode = SubViewport.UPDATE_ONCE
		_port.set_meta("size", _port.size)
		_port.set_meta("lands", wanted.keys())
		_port.set_meta("moving", now != next)
		_port.set_meta("stirred", stirred)


## Lo que ya ha perdido un campo que se va sin que venga otro paisaje: centro y radio (negativo, nada). Acaba antes
## de que la mesa vuelva a cubrirlo todo.
func leaving() -> Vector3:
	var next: int = field.target_terrain
	if field.current_terrain == next or has(FieldVisual.NAMES[next] if next >= 0 and next < FieldVisual.NAMES.size() else ""): return Vector3(0, 0, -100000)
	var wave: Vector4 = field.wave()
	return Vector3(wave.x, wave.y, wave.z * 1.8)


## La primera vez que un PC dibuja un campo, la tarjeta grafica prepara su shader y el duelo se para un
## quinto de segundo. Se hace con todos nada mas poner la mesa, uno por fotograma; despues ya los guarda.
func _warm_up() -> void:
	if _spare != null: _spare.queue_free()
	_spare = null
	_wait = 0.0
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _cold.is_empty(): return
	var code: String = _cold.pop_back()
	_spare = _swarm(1) if "INSTANCE_CUSTOM" in code or "MODEL_MATRIX" in code else MeshInstance3D.new()
	if _spare is MeshInstance3D: _spare.mesh = PlaneMesh.new()
	_put(_spare, _paint(code, {"to_screen": _style["to_screen"], "up": _style["up"], "eye": _style["eye"]}), _port)
	_port.render_target_update_mode = SubViewport.UPDATE_ONCE


## Shaders de otra capa que conviene preparar tambien (duel_relief_alive_kaiba.gd).
func also(codes: Array) -> void:
	_cold.append_array(codes.filter(func(code: String) -> bool: return not _shared.has(code)))


func _codes() -> Array:
	var result := []
	for terrain: String in LANDS: result.append_array(land(terrain).shaders(self))
	if moves: result.append_array([MOTES % ["blend_add", COMMON], MOTES % ["blend_mix", COMMON]])
	var once := {}
	for code: String in result: once[code] = true
	return once.keys().filter(func(code: String) -> bool: return not _shared.has(code))

shader_type canvas_item;
render_mode blend_premul_alpha;
// Grietas de las Sombras sobre media mesa. Los mapas (tools/field_damage.py) dicen a que distancia esta
// cada punto de su grieta y en que nivel nace; `level` (0-4) decide cuanto se ha abierto.

uniform sampler2D cracks : filter_linear, repeat_disable;       // distancia / 16, nacimiento / 4, grosor / 1.25
uniform sampler2D slabs : filter_linear, repeat_disable;        // junta / 8, luz de la cara, nacimiento / 4
uniform sampler2D glow : filter_linear, repeat_disable;         // resplandor en los niveles 2, 3 y 4
uniform sampler2D haze : filter_linear, repeat_disable;         // zona con humo, igual
uniform sampler2D marks : filter_linear, repeat_disable, hint_default_black;  // jeroglificos, su luz
uniform sampler2D smoke : filter_linear, repeat_enable;
uniform vec2 area = vec2(570.0, 300.0);
uniform vec2 origin = vec2(0.0, 300.0);
uniform float level = 0.0;
uniform float growing = 0.0;        // 1 mientras se abren: chispa en las puntas
uniform float gold = 0.0;           // 0-1: el sello recorre las grietas
uniform float gold_strength = 1.0;  // el oro se apaga cuando ya se han cerrado
uniform float beat = 0.0;           // latido
uniform float clock = 0.0;
uniform float min_heat = 0.0;       // luz minima (golpes)
uniform float fade = 1.0;
uniform float facing = 1.0;         // -1 en la mitad girada del rival: la luz viene del mismo lado
uniform bool letters = false;       // la mesa tiene jeroglificos
uniform vec4 piles[4];              // centros de mazo, cementerio...; z = 1 si se usa

vec4 over(vec4 base, vec3 color, float alpha) {
	float a = clamp(alpha, 0.0, 1.0);
	return vec4(color * a, a) + base * (1.0 - a);
}

float width_at(vec2 data) {
	return 2.4 * pow(max(level - data.x * 4.0, 0.0), 0.8) * data.y * 1.25;
}

float crack(vec2 uv) {
	vec3 c = texture(cracks, uv).rgb;
	float w = width_at(c.gb);
	return clamp((w * 0.5 - c.r * 16.0) * 1.6 + 0.5, 0.0, 1.0) * smoothstep(0.0, 0.4, w);
}

float joint(vec2 uv) {
	vec3 s = texture(slabs, uv).rgb;
	return (1.0 - smoothstep(1.2, 3.6, s.r * 8.0)) * smoothstep(0.0, 0.35, level - s.b * 4.0);
}

float by_level(vec3 values) {
	return values.r * clamp(level - 1.0, 0.0, 1.0) * (1.0 - clamp(level - 2.0, 0.0, 1.0))
		+ values.g * clamp(level - 2.0, 0.0, 1.0) * (1.0 - clamp(level - 3.0, 0.0, 1.0))
		+ values.b * clamp(level - 3.0, 0.0, 1.0);
}

void fragment() {
	vec2 point = origin + UV * area;
	vec3 map = texture(cracks, UV).rgb;
	float w = width_at(map.gb);
	float away = max(map.r * 16.0 - w * 0.5, 0.0);
	float split = crack(UV);
	float gap = joint(UV);
	float core = max(split, gap);

	float heat = max(min_heat, clamp(level - 1.0, 0.0, 1.0) * 0.5 + clamp(level - 2.0, 0.0, 1.0) * 0.12 + clamp(level - 3.0, 0.0, 1.0) * 0.23);
	float red = smoothstep(3.0, 4.0, level);
	float alive = 1.0 + beat * 0.55;
	vec3 hot = mix(vec3(0.753, 0.302, 1.0), vec3(1.0, 0.239, 0.557), red);
	vec3 deep = mix(vec3(0.416, 0.122, 0.816), vec3(0.639, 0.078, 0.604), red);
	vec3 shine = mix(vec3(0.804, 0.749, 1.0), vec3(1.0, 0.722, 0.847), red);
	float around = by_level(texture(glow, UV).rgb);
	// El centro de la mesa no se cruza.
	float half_cut = origin.y > 0.0 ? smoothstep(301.0, 306.0, point.y) : 1.0;
	vec4 c = vec4(0.0);

	// Losas hundidas: cada cara con su luz y el canto levantado.
	vec3 s = texture(slabs, UV).rgb;
	float sunk = smoothstep(0.0, 0.35, level - s.b * 4.0);
	float face = (s.g * 2.0 - 1.0) * facing;
	float lift = s.r * 8.0;
	c = over(c, vec3(0.0), sunk * (0.12 + max(-face, 0.0) * 0.75));
	c = over(c, vec3(0.788, 0.741, 0.91), sunk * clamp(face, 0.0, 0.6) * 0.2);
	c = over(c, vec3(0.902, 0.863, 1.0), sunk * (smoothstep(1.5, 3.0, lift) - smoothstep(3.0, 5.5, lift)) * clamp(0.25 + face * 0.5, 0.0, 1.0) * 0.6);

	// Sombra y luz alrededor de la grieta.
	float present = smoothstep(0.0, 0.5, w);
	c = over(c, vec3(0.0), exp(-away * away / 20.0) * present * min(0.28 + w * 0.06, 0.6));
	c = over(c, deep, around * 1.1 * heat * alive);
	c = over(c, hot, exp(-away * away / 12.0) * present * min(w * 0.11, 0.5) * heat * alive);

	// Humo de las Sombras.
	float cloud = by_level(texture(haze, UV).rgb) * smoothstep(2.0, 3.0, level);
	if (cloud > 0.003) {
		vec2 at = point / 210.0;
		float drift = texture(smoke, at * vec2(0.7, 1.1) + vec2(clock * 0.011, clock * -0.019) * facing).r;
		float curl = texture(smoke, at * 1.9 + vec2(clock * -0.023, clock * 0.013) * facing + drift * 0.16).r;
		float fog = smoothstep(0.4, 0.85, drift * 0.65 + curl * 0.35) * clamp(cloud, 0.0, 1.0);
		c = over(c, vec3(0.102, 0.027, 0.2), fog * 0.62);
		c = over(c, deep, fog * smoothstep(0.5, 0.8, curl) * 0.6 * alive);
	}

	vec2 shift = vec2(1.67) * facing / area;
	float lit = clamp(max(crack(UV - shift), joint(UV - shift)) - core, 0.0, 1.0);
	c = over(c, shine, lit * 0.42);
	c = over(c, vec3(0.027, 0.008, 0.059), core);
	float thread = clamp((w * 0.13 - map.r * 16.0) * 1.1 + 0.6, 0.0, 1.0) * smoothstep(1.2, 2.6, w);
	c = over(c, hot, thread * 1.2 * heat * alive);
	// La punta que avanza va encendida.
	float tip = split * growing * exp(-max(level - map.g * 4.0, 0.0) * 5.0);
	c = over(c, mix(shine, vec3(1.0), 0.5), tip * 0.9);
	c.rgb += hot * (tip * 0.5 + exp(-away * away / 40.0) * present * growing * 0.22 * exp(-max(level - map.g * 4.0, 0.0) * 4.0));

	// Nivel critico: se encienden los jeroglificos y los marcos de las pilas.
	if (red > 0.0) {
		float lamp = red * (0.72 + beat * 0.5);
		if (letters) {
			vec2 m = texture(marks, UV).rg;
			c = over(c, vec3(1.0, 0.122, 0.239), m.g * lamp);
			c = over(c, vec3(1.0, 0.42, 0.42), m.r * lamp);
		}
		for (int i = 0; i < 4; i++) {
			if (piles[i].z < 0.5) continue;
			vec2 q = abs(point - piles[i].xy) - vec2(26.0, 37.0);
			float d = abs(length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 3.0);
			c = over(c, vec3(1.0, 0.122, 0.239), exp(-d * d / 22.0) * 0.4 * lamp);
			c = over(c, vec3(1.0, 0.478, 0.478), clamp(1.15 - d, 0.0, 1.0) * 0.9 * lamp);
		}
	}

	// Sello de oro: entra por el arranque de cada grieta y corre hasta las puntas.
	if (gold > 0.0) {
		float born = min(map.g, gap > 0.5 && split < 0.5 ? s.b : 1.0) * 4.0 / max(level, 0.5);
		float poured = smoothstep(0.0, 0.25, gold * 1.3 - born) * gold_strength;
		float edge = poured * (1.0 - smoothstep(0.25, 0.6, gold * 1.3 - born));
		// Como el kintsugi: la junta de metal, con canto claro arriba y un halo corto.
		c = over(c, vec3(0.95, 0.58, 0.1), exp(-away * away / 22.0) * present * (0.22 + edge * 0.4) * poured);
		c = over(c, vec3(0.86, 0.56, 0.13), max(core, clamp(1.0 - away * 1.4, 0.0, 1.0) * present) * poured);
		c = over(c, vec3(1.0, 0.86, 0.5), core * clamp(1.0 - lit + thread, 0.0, 1.0) * 0.75 * poured);
		c = over(c, vec3(1.0, 0.97, 0.85), max(thread * 0.85, core * edge) * poured);
	}
	COLOR = c * fade * half_cut;
}

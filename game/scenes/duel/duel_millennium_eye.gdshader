shader_type canvas_item;
render_mode blend_premul_alpha;
// Ojo del milenio en relieve (duel_millennium_eye.gd). `shape`, en pixeles de fie_eye:
// r = distancia al borde de los parpados (positiva dentro), g = distancia dentro del hueco del ojo.
uniform sampler2D shape : filter_linear, repeat_disable;
uniform vec2 size = vec2(312.0, 195.0);
uniform vec2 middle = vec2(156.0, 98.0);
uniform vec3 tone : source_color = vec3(0.16, 0.34, 0.64);
uniform float power = 0.0;         // 0 en calma, 1 encendido
const float RING = 32.0;
const float GEM = 22.0;

vec3 gold(float s) {
	vec3 low = vec3(0.17, 0.09, 0.025);
	vec3 mid = vec3(0.62, 0.43, 0.15);
	vec3 high = vec3(0.98, 0.88, 0.64);
	s = clamp(s, 0.0, 1.0);
	return s < 0.5 ? mix(low, mid, s * 2.0) : mix(mid, high, s * 2.0 - 1.0);
}

void fragment() {
	vec2 at = UV * size;
	vec2 from = at - middle;
	vec2 d = texture(shape, UV).rg;
	float soft = max(fwidth(at.x), 0.35);
	vec2 px = 1.0 / size;
	vec2 slope = vec2(texture(shape, UV + vec2(px.x, 0.0)).r - texture(shape, UV - vec2(px.x, 0.0)).r,
		texture(shape, UV + vec2(0.0, px.y)).r - texture(shape, UV - vec2(0.0, px.y)).r) * 0.5;
	vec2 light = vec2(0.45, 0.9);
	float lid = smoothstep(-soft, soft, d.r);
	float hollow = smoothstep(-soft, soft, d.g);
	float r = length(from);
	float ring = 1.0 - smoothstep(RING - soft, RING + soft, r);
	float gem = 1.0 - smoothstep(GEM - soft, GEM + soft, r);

	// Sombra en la piedra y resplandor del color del momento.
	float near = max(d.r, d.g);
	float shadow = exp(-max(-near, 0.0) / 5.0) * 0.5;
	float halo = exp(-max(-near, 0.0) / 9.0) * power * 0.6;
	vec2 rim = smoothstep(vec2(0.0), size * 0.1, at) * smoothstep(vec2(0.0), size * 0.1, size - at);
	float inside = rim.x * rim.y;
	vec3 color = tone * halo * inside;
	float alpha = shadow * inside;

	// Hueco del ojo.
	vec3 deep = vec3(0.03, 0.02, 0.06) + tone * (0.06 + 0.4 * power) * exp(-max(r - RING, 0.0) / 22.0);
	color = mix(color, deep, hollow);
	alpha = mix(alpha, 1.0, hollow);

	// Parpados: canto biselado, surco y dos brillos en diagonal.
	float edge = clamp(1.0 - d.r / 3.4, 0.0, 1.0);
	float along = from.x - from.y * 0.9;
	float shade = 0.33 - from.y / size.y * 0.2 + dot(slope, light) * edge * 0.42;
	shade += 0.26 * exp(-pow((along + 38.0) / 18.0, 2.0)) + 0.18 * exp(-pow((along - 58.0) / 10.0, 2.0));
	float fine = 1.0 - smoothstep(0.8, 1.8, soft);   // el surco no cabe si el ojo se ve pequeno
	shade -= fine * 0.3 * exp(-pow((d.r - 5.8) / 0.75, 2.0));
	shade += fine * 0.12 * exp(-pow((d.r - 7.1) / 0.75, 2.0));
	color = mix(color, gold(shade) + tone * power * 0.1, lid);
	alpha = mix(alpha, 1.0, lid);

	// Aro y gema.
	float bulge = (r - (RING + GEM) * 0.5) / ((RING - GEM) * 0.5);
	float turn = dot(from / max(r, 0.001), -light) * bulge;
	color = mix(color, gold(0.45 + turn * 0.36) + tone * power * 0.16, ring);
	alpha = mix(alpha, 1.0, ring);
	vec2 g = from / GEM;
	vec3 stone = tone * clamp(1.1 - length(g) * 0.75, 0.12, 1.0);
	stone += tone * exp(-dot((g - vec2(0.0, 0.45)) / vec2(0.55, 0.32), (g - vec2(0.0, 0.45)) / vec2(0.55, 0.32))) * (0.6 + power);
	vec2 glint = (g + vec2(0.36, 0.45)) / vec2(0.25, 0.15);
	stone += vec3(0.6) * exp(-dot(glint, glint));
	color = mix(color, stone, gem);
	COLOR = vec4(color, alpha);
}

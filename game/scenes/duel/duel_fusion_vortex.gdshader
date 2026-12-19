shader_type canvas_item;
render_mode blend_premul_alpha;
// Remolino de la fusion: dos brazos con el color de cada material y el corazon encendido.

uniform vec3 first = vec3(1.0, 0.58, 0.16);
uniform vec3 second = vec3(0.58, 0.2, 1.0);
uniform vec3 born = vec3(0.72, 0.36, 1.0);
uniform float turn = 0.0;
uniform float power = 0.0;
uniform float tight = 2.0;       // cuanto se enrosca

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	if (r > 1.0) discard;
	float angle = atan(p.y, p.x);
	float spiral = angle + tight * log(max(r, 0.02)) - turn;
	vec2 w = vec2(cos(spiral), sin(spiral)) * 1.6;
	float n = noise(w * 2.2 + vec2(r * 5.0, 0.0)) * 0.6 + noise(w * 5.0 + vec2(0.0, r * 9.0)) * 0.4;
	float arm = pow(abs(sin(spiral)), 1.5);
	float thread = pow(0.5 + 0.5 * sin(spiral * 9.0 + n * 7.0), 5.0);
	vec3 tone = mix(second, first, smoothstep(0.35, 0.65, 0.5 + 0.5 * sin(spiral)));
	float edge = smoothstep(1.0, 0.72, r);
	vec3 color = tone * (arm * (0.28 + 0.75 * n) + thread * 0.5 * arm) * edge * (0.55 + 0.7 * (1.0 - r));
	color += mix(born, vec3(1.0), 0.55) * exp(-r * 7.0) * 1.5;
	color += born * exp(-abs(r - 0.9 - 0.02 * sin(angle * 6.0 + turn * 3.0)) * 70.0) * 0.5;
	COLOR = vec4(color * power, 0.72 * edge * power);
}

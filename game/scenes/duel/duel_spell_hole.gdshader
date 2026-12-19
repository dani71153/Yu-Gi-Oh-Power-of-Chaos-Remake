shader_type canvas_item;
// Remolino de Agujero Oscuro (duel_spell_fx.gd): brazos morados, borde blanco y centro negro.

uniform float turn = 0.0;
uniform float power = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }

float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float w = a + 2.6 / (r + 0.16) + turn;
	vec2 q = vec2(cos(w), sin(w)) * 2.2;
	float n = noise(q * 1.6 + r * 5.0) * 0.6 + noise(q * 4.5 - r * 9.0) * 0.4;
	float arms = pow(0.5 + 0.5 * sin(w * 3.0 + n * 3.0), 1.6);
	float rim = exp(-pow((r - 0.33) / 0.035, 2.0)) + 0.55 * exp(-pow((r - 0.36) / 0.09, 2.0));
	float core = smoothstep(0.33, 0.30, r);
	vec3 c = mix(vec3(0.05, 0.0, 0.12), vec3(0.45, 0.10, 0.95), arms * n * 1.5);
	c += vec3(0.9, 0.45, 1.0) * pow(arms * n, 3.0) * 1.8 * (1.0 - r);
	c += vec3(1.0, 0.78, 1.0) * rim * (0.75 + 0.5 * sin(a + turn * 2.0));
	float cover = smoothstep(1.0, 0.55, r) * (0.35 + arms * 0.75 + (1.0 - r) * 0.8);
	COLOR = vec4(c * (1.0 - core) * 1.15, clamp(cover + core, 0.0, 1.0) * power);
}

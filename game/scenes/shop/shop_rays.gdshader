shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Haces que salen de la camara acorazada al abrirse (shop_fx_vault.gd).

uniform float clock = 0.0;
uniform float force = 0.0;
uniform vec3 tone : source_color = vec3(0.16, 0.55, 1.0);

float beam(float turn) {
	float at = fract(turn) * 60.0;
	float a = fract(sin(mod(floor(at), 60.0) * 78.233) * 43758.5453);
	float b = fract(sin(mod(floor(at) + 1.0, 60.0) * 78.233) * 43758.5453);
	return mix(pow(a, 2.2), pow(b, 2.2), fract(at));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	float turn = atan(p.y, p.x) / TAU;
	float k = (beam(turn + clock * 0.0306) + beam(turn - clock * 0.0194 + 0.25)) * 0.6;
	k *= pow(clamp(1.0 - far, 0.0, 1.0), 1.3) * clamp(far * 620.0 / 90.0, 0.0, 1.0) * force;
	vec3 light = tone * k;
	COLOR = vec4(light, clamp(dot(light, vec3(0.3333)), 0.0, 1.0) * 0.85);
}

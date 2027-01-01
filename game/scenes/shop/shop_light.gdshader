shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Luz de la tienda de Kaiba: se suma a lo que hay debajo sin quemarlo del todo, como una pantalla.

void fragment() {
	vec3 light = COLOR.rgb * COLOR.a;
	COLOR = vec4(light, clamp(dot(light, vec3(0.3333)), 0.0, 1.0) * 0.85);
}

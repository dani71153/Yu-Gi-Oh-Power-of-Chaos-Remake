shader_type canvas_item;
render_mode blend_add, unshaded;
// Carta de luz de las animaciones de Kaiba: bordes de la ilustracion y lineas de barrido.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	const vec3 GREY = vec3(0.3, 0.59, 0.11);
	float mid = dot(texture(TEXTURE, UV).rgb, GREY);
	float wide = dot(texture(TEXTURE, UV + vec2(0.007, 0.0)).rgb - texture(TEXTURE, UV - vec2(0.007, 0.0)).rgb, GREY);
	float tall = dot(texture(TEXTURE, UV + vec2(0.0, 0.005)).rgb - texture(TEXTURE, UV - vec2(0.0, 0.005)).rgb, GREY);
	float edge = clamp(length(vec2(wide, tall)) * 2.2, 0.0, 0.95);
	float lines = 0.74 + 0.26 * sin((UV.y * 58.0 - TIME * 2.0) * 6.2832);
	COLOR = vec4(tint.rgb * (0.16 * mid + edge) * lines, tint.a);
}

shader_type canvas_item;
render_mode unshaded;
// Carta convertida en holograma (menu de fusion de Kaiba): el rojo del color es la fuerza, el alfa, la opacidad.
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 card = texture(TEXTURE, UV);
	float grey = dot(card.rgb, vec3(0.333));
	vec3 light = grey * vec3(0.45, 0.95, 1.25) + vec3(0.0, 0.06, 0.12);
	float lines = 1.0 - 0.13 * step(0.5, fract(UV.y * 48.0 - TIME * 0.6));
	COLOR = vec4(mix(card.rgb, light * lines, tint.r) * tint.g, card.a * tint.a);
}

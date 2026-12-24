shader_type canvas_item;
render_mode unshaded;
// La simulacion falla (Kaiba): franjas de la pantalla corridas, colores separados y bloques muertos
// alrededor de `focus`. `beat` cambia a saltos; con `amount` 0 no se ve nada.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform float beat = 0.0;
uniform vec2 focus = vec2(0.5);
uniform vec2 reach = vec2(0.5);

float chance(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float near = (1.0 - smoothstep(0.55, 1.0, length((UV - focus) / reach))) * amount;
	float row = floor(UV.y * 44.0 + chance(vec2(beat, 3.0)) * 4.0);
	float column = floor(UV.x * 6.0 + chance(vec2(row, 5.0)) * 3.0);
	float torn = step(1.0 - 0.42 * near, chance(vec2(row, beat))) * step(0.3, chance(vec2(row + column * 13.0, beat + 7.0)));
	float push = (chance(vec2(row, beat + 1.0)) - 0.5) * 0.13 * torn * near;
	float split = (0.0014 + 0.0075 * torn) * near;
	vec3 color = vec3(textureLod(screen, SCREEN_UV + vec2(push + split, 0.0), 0.0).r, textureLod(screen, SCREEN_UV + vec2(push, 0.0), 0.0).g,
		textureLod(screen, SCREEN_UV + vec2(push - split, 0.0), 0.0).b);
	vec2 block = floor(UV * vec2(40.0, 95.0) + vec2(chance(vec2(floor(UV.y * 95.0), beat)), 0.0));
	float dead = step(1.0 - 0.02 * near, chance(block + beat));
	float tone = chance(block + 9.0);
	color = mix(color, tone < 0.4 ? vec3(0.27, 0.84, 1.0) : tone < 0.8 ? vec3(1.0, 0.24, 0.78) : vec3(1.0), dead * 0.85);
	COLOR = vec4(color, step(0.001, near));
}

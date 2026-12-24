shader_type canvas_item;
render_mode unshaded;
// Oscurece la mesa menos los cuadrilateros de `corners` (cuatro esquinas seguidas cada uno).
uniform vec2 corners[64];
uniform int count = 0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float shade = 1.0;
	for (int i = 0; i < count; i++) {
		float near = 1000.0;
		for (int k = 0; k < 4; k++) {
			vec2 a = corners[i * 4 + k];
			vec2 way = corners[i * 4 + (k + 1) % 4] - a;
			near = min(near, dot(at - a, vec2(-way.y, way.x)) / max(length(way), 0.001));
		}
		shade = min(shade, 1.0 - smoothstep(-2.5, 1.5, near));
	}
	COLOR.a *= shade;
}

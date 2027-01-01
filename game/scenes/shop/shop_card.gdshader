shader_type canvas_item;
render_mode unshaded;
// Una carta en el aire de la tienda de Kaiba: gira con perspectiva y puede ser todavia un holograma.
// Se dibuja como un cuadrado de 1x1 y aqui toma su sitio (shop_card.gd).

uniform vec2 size = vec2(200.0, 290.0);
uniform float turn = 0.0;
uniform float nod = 0.0;
uniform float focus = 1500.0;
uniform bool mirrored = false;
uniform bool lying = false;                     // tumbada en un cuadrilatero: corners y su profundidad
uniform vec2 corners[4];
uniform float depths[4];
uniform float clock = 0.0;
uniform float hologram : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sweep = vec3(-1.0, 0.1, 0.0);      // por donde va el brillo que la cruza, su ancho y su fuerza
uniform vec2 heat = vec2(-1.0, 0.0);            // fila recien impresa y cuanto calor le queda
uniform vec2 window = vec2(-9999.0, 9999.0);    // lo que se ve, en vertical y en medidas del dibujo
uniform float tear = 0.0;
uniform float cuts[7];
uniform float slips[8];
uniform float red = 0.0;
uniform float shade = 1.0;
uniform float fade = 1.0;

varying vec3 depth_uv;
varying vec2 place;

void vertex() {
	vec2 p = VERTEX * size;
	float x = p.x * cos(turn);
	float z = p.x * sin(turn);
	float y = p.y * cos(nod) - z * sin(nod);
	z = p.y * sin(nod) + z * cos(nod);
	float k = focus / (focus + z);
	VERTEX = vec2(x, y) * k;
	if (lying) {
		int i = UV.y < 0.5 ? (UV.x < 0.5 ? 0 : 1) : (UV.x < 0.5 ? 3 : 2);
		VERTEX = corners[i];
		k = depths[i];
	}
	place = VERTEX;
	vec2 uv = UV;
	if (mirrored) uv.x = 1.0 - uv.x;
	depth_uv = vec3(uv * k, k);
}

void fragment() {
	vec2 uv = depth_uv.xy / depth_uv.z;
	vec2 rim = min(uv, 1.0 - uv) / max(fwidth(uv), vec2(1e-5)) + 0.5;
	if (place.y < window.x || place.y > window.y) discard;
	vec2 at = uv;
	if (tear > 0.0) {
		float slip = slips[7];
		for (int i = 6; i >= 0; i--) if (uv.y < cuts[i]) slip = slips[i];
		at.x = fract(at.x + slip * tear);
	}
	vec4 art = texture(TEXTURE, at);
	vec3 c = art.rgb;
	if (hologram > 0.0) {
		float grey = dot(c, vec3(0.3, 0.59, 0.11));
		vec3 ghost = (0.52 * c + 0.48 * grey * vec3(0.45, 0.88, 1.30)) * (0.95 + 0.07 * sin(uv.y * 290.0 * 1.55 - clock * 9.0)) + vec3(0.0, 0.045, 0.11);
		float band = (uv.y * 1.5 - 0.25 - mod(clock * 0.55, 1.5)) / 0.03;
		c = mix(c, ghost + exp(-band * band) * 0.22, hologram);
	}
	if (heat.y > 0.0) c += exp(-max(uv.y - heat.x, 0.0) / 0.07) * heat.y * vec3(0.55, 0.80, 1.0) * 0.85;
	if (sweep.z > 0.0) {
		float line = ((uv.x + uv.y * 0.6) / 1.6 - sweep.x * 1.3 + 0.15) / sweep.y;
		c += exp(-line * line) * sweep.z * vec3(0.75, 0.92, 1.0);
	}
	c *= mix(vec3(1.0), vec3(1.5, 0.65, 0.65), red);
	COLOR = vec4(clamp(c, 0.0, 1.0) * shade, art.a * fade * clamp(min(rim.x, rim.y), 0.0, 1.0));
}

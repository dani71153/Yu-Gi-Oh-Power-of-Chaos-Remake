shader_type canvas_item;
render_mode unshaded;
// La tapa del maletin (cases_open.gd): un cuadrado de 1x1 que toma las cuatro esquinas, con su perspectiva.

uniform sampler2D metal : filter_linear_mipmap;  // la forma: el recorte de la lamina
uniform bool written = false;                    // por dentro lleva lo escrito, sobre fondo negro
uniform vec2 corners[4];
uniform float depths[4];
uniform float shade = 1.0;

varying vec3 depth_uv;

void vertex() {
	int i = UV.y < 0.5 ? (UV.x < 0.5 ? 0 : 1) : (UV.x < 0.5 ? 3 : 2);
	VERTEX = corners[i];
	depth_uv = vec3(UV * depths[i], depths[i]);
}

void fragment() {
	vec2 uv = depth_uv.xy / depth_uv.z;
	float solid = texture(metal, uv).a;
	vec3 c = texture(TEXTURE, uv).rgb;
	if (written) c /= max(solid, 0.05);
	COLOR = vec4(min(c, vec3(1.0)) * shade, solid);
}

shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled;
// quem falou naquela noite: so o contorno, como luz em poeira
uniform vec3 cor : source_color = vec3(1.0, 0.72, 0.42);
uniform float forca = 0.0;
varying float alto;
void vertex() { alto = VERTEX.y; }
void fragment() {
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float risco = 0.75 + 0.25 * sin(alto * 46.0 - TIME * 5.0);
	ALBEDO = cor;
	ALPHA = clamp(forca * (0.10 + 0.75 * borda) * risco, 0.0, 1.0);
}

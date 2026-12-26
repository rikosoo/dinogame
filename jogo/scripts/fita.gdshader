shader_type spatial;
render_mode cull_disabled;
// Pano preso por uma ponta (x = 0), esticado pelo vento ao longo de +x. Quanto mais longe do no, mais ele bate.
uniform vec3 cor : source_color = vec3(0.55, 0.05, 0.04);
uniform float bate = 1.0;
uniform float comprido = 1.0;
varying float k;
void vertex() {
	k = clamp(VERTEX.x / comprido, 0.0, 1.0);
	float o = sin(k * 7.0 - TIME * 9.0) * 0.6 + sin(k * 13.0 - TIME * 14.0) * 0.3;
	VERTEX.z += o * k * 0.16 * comprido * bate;
	VERTEX.y += (cos(k * 5.0 - TIME * 6.0) * 0.06 * bate - 0.10 * k) * k * comprido;
}
void fragment() {
	ALBEDO = cor * (0.75 + 0.35 * sin(k * 9.0 - TIME * 9.0));
	ROUGHNESS = 0.95;
	BACKLIGHT = cor * 0.7;
}

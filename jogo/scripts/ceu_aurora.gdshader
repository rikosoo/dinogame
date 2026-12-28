shader_type sky;
// Noite sem lua, estrelas, e a aurora que acende e apaga.
#include "res://scripts/aurora.gdshaderinc"
uniform float forca = 1.0;
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.020, 0.040, 0.050), vec3(0.003, 0.007, 0.014), smoothstep(0.0, 0.55, y));
	c += vec3(0.02, 0.16, 0.09) * forca * exp(-y * 5.0) * 0.55;
	vec2 q = vec2(atan(EYEDIR.x, EYEDIR.z), EYEDIR.y) * 190.0;
	float e = h21a(floor(q));
	c += vec3(0.65, 0.78, 0.90) * step(0.9945, e) * smoothstep(0.45, 0.05, length(fract(q) - 0.5)) * smoothstep(0.05, 0.4, y) * (0.95 - 0.55 * forca);
	c += aurora(EYEDIR, TIME, forca, AT_CUBEMAP_PASS ? 6 : 20, h21a(SKY_COORDS * 913.0));
	COLOR = c;
}

shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled;
// O fio de luz da aurora: some nas bordas, no alto e no chao, e ondula devagar.
#include "res://scripts/aurora.gdshaderinc"
varying float alto;
varying vec3 wp;
void vertex() { alto = UV.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float borda = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.6);
	float fio = 0.55 + 0.9 * n2a(vec2(atan(wp.x, wp.z) * 9.0 + wp.y * 0.10, TIME * 0.25 + wp.y * 0.05));
	float pe = smoothstep(0.0, 0.35, alto * 2.0) * smoothstep(1.0, 0.94, alto * 2.0);
	ALBEDO = mix(vec3(0.05, 0.55, 0.25), vec3(0.05, 0.30, 0.32), smoothstep(0.30, 0.0, alto)) * 0.22;
	ALPHA = clamp(borda * fio * pe, 0.0, 1.0);
}

shader_type spatial;
// O lago parado: o ceu inteiro de cabeca para baixo.
#include "res://scripts/aurora.gdshaderinc"
uniform sampler2D ondas : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D fundo_tela : hint_depth_texture, filter_nearest;
uniform float forca = 1.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 n = (texture(ondas, wp.xz * 0.05 + TIME * vec2(0.004, -0.005)).xy - 0.5) * 0.045 + (texture(ondas, wp.xz * 0.22 - TIME * vec2(0.006, 0.004)).xy - 0.5) * 0.02;
	vec3 nm = normalize(vec3(n.x, 1.0, n.y));
	vec3 olhar = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 r = reflect(olhar, nm);
	r.y = abs(r.y);
	float fr = 0.22 + 0.78 * pow(1.0 - max(dot(-olhar, nm), 0.0), 3.0);
	float z = texture(fundo_tela, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float funda = max(0.0, VERTEX.z - v.z / v.w);
	ALBEDO = vec3(0.004, 0.010, 0.010);
	EMISSION = (aurora(r, TIME, forca, 12, h21a(SCREEN_UV * 733.0)) * 0.85 + vec3(0.010, 0.022, 0.028) + vec3(0.01, 0.09, 0.05) * forca * exp(-r.y * 5.0)) * fr;
	NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	ROUGHNESS = 0.06;
	SPECULAR = 0.3;
	ALPHA = smoothstep(0.0, 0.35, funda);
}

shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A figura grande jogada na nevoa: um clarao que some nas bordas, com o bicho dentro.
uniform sampler2D figura : filter_linear_mipmap, repeat_disable;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;
uniform float forca = 0.0;
void fragment() {
	vec2 uv = UV + 0.006 * vec2(sin(TIME * 5.0 + UV.y * 9.0), cos(TIME * 4.1 + UV.x * 7.0));
	float s = textureLod(figura, uv, 2.0).a;
	float halo = smoothstep(0.52, 0.12, length((UV - vec2(0.5, 0.52)) * vec2(0.95, 1.0)));
	float d = texture(fundo, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float macio = clamp((VERTEX.z - v.z / v.w) / 1.5, 0.0, 1.0);
	float pisca = 0.92 + 0.08 * sin(TIME * 43.0) * sin(TIME * 17.0);
	ALBEDO = mix(vec3(0.80, 0.56, 0.32) * pisca, vec3(0.008, 0.010, 0.010), s);
	ALPHA = halo * forca * macio * mix(0.42, 0.95, s);
}

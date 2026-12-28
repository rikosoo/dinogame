shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// Agua caindo de uma comporta, vista de longe: riscos que descem, bordas rasgadas e bruma no pe.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.42, 0.52, 0.58);
uniform float clarao = 0.0;
void fragment() {
	float a = texture(ruido, vec2(UV.x * 0.9, UV.y * 0.22 - TIME * 0.10)).r;
	float b = texture(ruido, vec2(UV.x * 2.6 + 0.3, UV.y * 0.5 - TIME * 0.19)).r;
	float n = a * 0.55 + b * 0.45;
	float lado = smoothstep(0.0, 0.22, UV.x + (n - 0.5) * 0.25) * smoothstep(0.0, 0.22, 1.0 - UV.x + (n - 0.5) * 0.25);
	ALBEDO = cor * (0.45 + 0.9 * n) * (1.0 + clarao * 1.6);
	ALPHA = clamp(lado * smoothstep(0.25, 0.60, n + 0.20 * (1.0 - UV.y)) * smoothstep(1.0, 0.72, UV.y) * 0.85, 0.0, 1.0);
}

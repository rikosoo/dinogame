shader_type spatial;
render_mode cull_disabled, depth_draw_never;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
void fragment() {
	float q = UV.y * UV.y;
	float a = texture(ruido, vec2(UV.x * 1.3, UV.y * 0.55 - TIME * 0.42)).r;
	float b = texture(ruido, vec2(UV.x * 3.1 + 0.4, UV.y * 1.1 - TIME * 0.71)).r;
	float f = smoothstep(0.30, 0.75, a * 0.6 + b * 0.55);
	float borda = smoothstep(0.0, 0.22, UV.x) * smoothstep(1.0, 0.78, UV.x);
	ALBEDO = mix(vec3(0.62, 0.68, 0.70), vec3(1.0), f);
	EMISSION = vec3(0.20, 0.19, 0.17) * f;
	ALPHA = borda * mix(0.45 + 0.5 * f, 0.25 + 0.6 * f, q);
	ROUGHNESS = 0.6;
	BACKLIGHT = vec3(0.6, 0.5, 0.4);
}

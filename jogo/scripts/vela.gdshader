shader_type spatial;
render_mode cull_back;
// Vela do Espinossauro. Cor por vertice: R espinho osseo, G altura na vela, B manchas. A pele fina deixa passar a luz.
uniform vec3 pele : source_color = vec3(0.16, 0.055, 0.035);
uniform vec3 osso : source_color = vec3(0.075, 0.070, 0.055);
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
uniform sampler2D relevo : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec4 m = texture(manchas, UV * 0.55);
	vec4 f = texture(manchas, UV * vec2(3.0, 0.8));
	float faixa = smoothstep(0.35, 0.75, COLOR.b + (m.r - 0.5) * 0.8);
	vec3 c = mix(pele * 0.55, pele * 1.5, faixa) * (0.7 + 0.6 * f.g);
	c = mix(c, osso, clamp(COLOR.r * 0.75 + (1.0 - smoothstep(0.02, 0.30, COLOR.g)) * 0.8, 0.0, 1.0));
	c *= mix(1.0, 0.45, smoothstep(0.80, 1.0, COLOR.g + (m.g - 0.5) * 0.25));
	ALBEDO = c;
	ROUGHNESS = clamp(0.42 + (m.b - 0.5) * 0.4, 0.2, 1.0);
	NORMAL_MAP = texture(relevo, UV * 1.4).rgb;
	NORMAL_MAP_DEPTH = 0.6;
	SPECULAR = 0.5;
	BACKLIGHT = pele * 2.2 * (1.0 - COLOR.r * 0.85) * smoothstep(0.05, 0.35, COLOR.g);
}

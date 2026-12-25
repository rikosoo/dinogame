shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Sangue na roupa e nos ferimentos: por cima de qualquer material do corpo.
uniform float quanto = 0.0;
uniform float seco = 0.0;
uniform vec3 fresco = vec3(0.20, 0.004, 0.004);      // sangue; a lama usa as mesmas manchas, em marrom
uniform vec3 velho = vec3(0.075, 0.016, 0.010);
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;

void fragment() {
	float a = texture(ruido, UV * 0.55).r;
	float b = texture(ruido, UV * 4.0 + 0.37).r;
	float n = a * 0.72 + b * 0.28;
	float corte = mix(1.0, 0.545, quanto);
	float m = smoothstep(corte, corte + 0.07, n);
	ALBEDO = mix(fresco, velho, seco);
	ROUGHNESS = mix(0.22, 0.85, seco);
	ALPHA = m * 0.94 * step(0.01, quanto);
}

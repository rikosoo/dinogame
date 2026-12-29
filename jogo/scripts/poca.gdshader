shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
// Uma poca rasa no barro: escura, espelhada, com aneis que correm quando o chao treme.
uniform float idade = 9.0;
uniform float batida = 0.0;
float borda(vec2 p) { float a = atan(p.y, p.x); return 0.80 + 0.07 * sin(a * 3.0 + 0.6) + 0.05 * sin(a * 5.0 + 2.0) + 0.03 * sin(a * 9.0); }
float onda(vec2 p) {
	float r = length(p);
	float frente = idade * 1.15;
	return sin((r - frente) * 58.0) * exp(-pow((r - frente * 0.8) * 3.0, 2.0)) * exp(-idade * 1.7);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p) / borda(p);
	float e = 0.01;
	float h = onda(p);
	vec2 g = vec2(onda(p + vec2(e, 0.0)) - h, onda(p + vec2(0.0, e)) - h) / e;
	g += 0.25 * vec2(sin(p.x * 9.0 + TIME * 1.3), cos(p.y * 11.0 + TIME * 1.1));
	NORMAL = normalize(NORMAL + (TANGENT * g.x + BINORMAL * -g.y) * 0.030);
	ALBEDO = mix(vec3(0.010, 0.016, 0.018), vec3(0.030, 0.026, 0.020), smoothstep(0.75, 1.0, r));
	ROUGHNESS = mix(0.04, 0.6, smoothstep(0.85, 1.0, r));
	SPECULAR = 0.9;
	EMISSION = vec3(0.10, 0.15, 0.17) * (0.035 + 0.30 * smoothstep(0.35, 0.95, h)) * (1.0 - smoothstep(0.82, 1.0, r));
	ALPHA = 1.0 - smoothstep(0.86, 1.02, r);
}

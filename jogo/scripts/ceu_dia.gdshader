shader_type sky;
uniform float dia = 1.0;            // 0 = antes do sol, 1 = sol nascido
uniform vec3 sol_dir = vec3(0.2, 0.2, -1.0);
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += n2(p) * a; p = p * 2.07 + 3.1; a *= 0.5; } return s; }
void sky() {
	float y = max(EYEDIR.y, 0.0);
	float d = max(dot(EYEDIR, normalize(sol_dir)), 0.0);
	vec3 noite = mix(vec3(0.10, 0.13, 0.17), vec3(0.03, 0.05, 0.09), smoothstep(0.0, 0.5, y));
	vec3 manha = mix(vec3(0.92, 0.62, 0.36), vec3(0.62, 0.55, 0.50), smoothstep(0.0, 0.22, y));
	manha = mix(manha, vec3(0.20, 0.31, 0.44), smoothstep(0.12, 0.75, y));
	vec3 c = mix(noite, manha, dia);
	c += vec3(1.0, 0.55, 0.22) * (pow(d, 7.0) * 0.45 + pow(d, 60.0) * 0.9) * (0.25 + 0.75 * dia);
	if (EYEDIR.y > 0.02) {
		vec2 p = EYEDIR.xz / (EYEDIR.y + 0.12);
		float n = smoothstep(0.46, 0.80, fbm(p * vec2(0.9, 2.1) + TIME * 0.004));
		vec3 luz = mix(vec3(0.16, 0.18, 0.22), mix(vec3(0.72, 0.52, 0.45), vec3(1.5, 0.95, 0.55), pow(d, 3.0)), dia);
		c = mix(c, luz, n * 0.65 * smoothstep(0.02, 0.25, y));
	}
	c = mix(c, vec3(4.0, 2.9, 1.7), smoothstep(0.9990, 0.9995, d) * smoothstep(0.1, 0.5, dia));
	COLOR = c;
}

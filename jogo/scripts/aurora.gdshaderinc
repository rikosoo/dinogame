// As cortinas da aurora. d: direcao do olhar; t: tempo; f: 0 apagada, 1 acesa.
float h21a(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2a(vec2 p) { vec2 i = floor(p), g = fract(p); g = g * g * (3.0 - 2.0 * g); return mix(mix(h21a(i), h21a(i + vec2(1.0, 0.0)), g.x), mix(h21a(i + vec2(0.0, 1.0)), h21a(i + vec2(1.0, 1.0)), g.x), g.y); }
vec3 aurora(vec3 d, float t, float f, int passos, float grao) {
	if (d.y < 0.02 || f < 0.004) { return vec3(0.0); }
	vec3 soma = vec3(0.0);
	for (int i = 0; i < passos; i++) {
		float k = (float(i) + grao) / float(passos);
		vec2 p = d.xz / (d.y + 0.10) * (1.0 + 1.15 * k);        // cada passo, uma altura da cortina
		p.y += 1.1 * sin(p.x * 0.55 + t * 0.05) + 0.45 * sin(p.x * 1.7 - t * 0.09);
		float dobra = n2a(vec2(p.x * 0.75 + t * 0.03, p.y * 0.5));
		float a = abs(fract(p.y * 0.30 + dobra * 0.55 - t * 0.006) - 0.5) * 2.0;
		float fio = exp(-pow((1.0 - a) * 8.5, 2.0)) + 0.30 * exp(-pow((1.0 - a) * 2.6, 2.0));
		float raio = 0.45 + 0.85 * n2a(vec2(p.x * 6.5 + dobra * 4.0, t * 0.35)) * n2a(vec2(p.x * 1.6 - t * 0.12, 3.0));
		vec3 c = mix(vec3(0.06, 1.00, 0.42), vec3(0.05, 0.62, 0.70), smoothstep(0.15, 0.50, k));
		c = mix(c, vec3(0.62, 0.10, 0.62), smoothstep(0.50, 1.0, k));
		soma += c * fio * raio * exp(-k * 2.4) * smoothstep(0.0, 0.10, k + 0.03);
	}
	return soma / float(passos) * 6.2 * f * smoothstep(0.02, 0.22, d.y);
}

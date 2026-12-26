shader_type spatial;
// Olho de T. rex: iris ambar com fibras, pupila, borda escura e umidade.
// Nao tem luz propria: so devolve a lanterna, como olho de bicho no escuro.
uniform vec3 dentro : source_color = vec3(0.86, 0.50, 0.10);
uniform vec3 fora : source_color = vec3(0.30, 0.10, 0.02);
uniform vec3 reflexo : source_color = vec3(1.0, 0.62, 0.20);
varying float pup;
varying float iris;
float acaso(float a) { return fract(sin(a * 91.7) * 43758.5); }
float fibra(float a, float n) { float i = floor(a * n); return mix(acaso(i), acaso(mod(i + 1.0, n)), smoothstep(0.0, 1.0, fract(a * n))); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x) / TAU + 0.5;
	float f = fibra(a, 74.0) * 0.6 + fibra(a, 31.0) * 0.4;
	pup = 1.0 - smoothstep(0.20, 0.235, length(q * vec2(1.45, 0.92)) + 0.012 * f);
	iris = 1.0 - smoothstep(0.70, 0.78, r + 0.03 * f);
	vec3 c = mix(dentro, fora, smoothstep(0.24, 0.76, r + (f - 0.5) * 0.22)) * (0.45 + 0.9 * f);
	c = mix(vec3(0.045, 0.022, 0.012), c, iris);
	c *= 1.0 - 0.75 * smoothstep(0.58, 0.76, r) * iris;
	c *= mix(0.30, 1.0, smoothstep(0.75, 0.05, q.y));      // sombra da palpebra de cima
	ALBEDO = mix(c, vec3(0.003), pup);
	ROUGHNESS = 0.06;
	SPECULAR = 0.65;
	EMISSION = dentro * iris * (1.0 - pup) * 0.035 * f;
}
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += nl * ATTENUATION * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 420.0) * 3.0 * nl * ATTENUATION * LIGHT_COLOR;
	float volta = LIGHT_IS_DIRECTIONAL ? 0.0 : pow(clamp(dot(LIGHT, VIEW), 0.0, 1.0), 160.0);
	SPECULAR_LIGHT += volta * reflexo * (0.55 * pup + 0.16 * iris) * nl * ATTENUATION * LIGHT_COLOR;
}

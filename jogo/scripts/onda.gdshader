shader_type spatial;
render_mode cull_disabled;
// A frente da enxurrada: uma parede de agua barrenta que rola, com espuma na crista. z local: + e para onde ela vai.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
varying float espuma;
varying vec3 pl;

float altura(vec2 p) {
	float z = p.y;
	float perfil = mix(1.72, 0.0, smoothstep(-0.6, 1.9, z)) + 0.62 * exp(-pow((z + 0.1) * 1.5, 2.0));
	float n = textureLod(ruido, vec2(p.x * 0.11, z * 0.13 - TIME * 0.55), 0.0).r - 0.5;
	float n2 = textureLod(ruido, vec2(p.x * 0.31 + TIME * 0.12, z * 0.34 - TIME * 0.95), 0.0).r - 0.5;
	float forte = smoothstep(-5.0, 0.0, z) * (1.0 - 0.6 * smoothstep(1.2, 1.9, z));
	return perfil + (n * 1.1 + n2 * 0.18) * forte;
}

void vertex() {
	vec2 p = VERTEX.xz;
	float h = altura(p);
	vec3 nm = normalize(vec3(h - altura(p + vec2(0.12, 0.0)), 0.12, h - altura(p + vec2(0.0, 0.12))));
	VERTEX.y = max(h, 0.02);
	NORMAL = nm;
	pl = VERTEX;
	espuma = smoothstep(-2.6, 0.2, p.y);
}

void fragment() {
	vec2 q = vec2(pl.x, pl.z - pl.y);                 // mede ao longo da face: assim a espuma nao estica
	float n = texture(ruido, q * 0.16 + vec2(0.0, -TIME * 0.45)).r;
	float n2 = texture(ruido, q * 0.42 + vec2(TIME * 0.08, -TIME * 0.8)).r;
	float n3 = texture(ruido, q * 1.3 + vec2(-TIME * 0.15, -TIME * 1.3)).r;
	float veio = 1.0 - abs(n2 * 2.0 - 1.0) * 2.2;    // rede de espuma, fina
	float crista = smoothstep(1.1, 2.1, pl.y + (n3 - 0.5) * 0.9);
	float pe = 1.0 - smoothstep(0.05, 0.55, pl.y + (n3 - 0.5) * 0.5);
	float e = clamp(smoothstep(0.55, 1.0, veio * 0.7 + n3 * 0.5) * 0.55 + crista * 0.8 + pe * 0.7, 0.0, 1.0) * espuma * smoothstep(0.30, 0.62, n3 + 0.18);
	ALBEDO = mix(vec3(0.030, 0.042, 0.032) * (0.7 + n * 0.8), vec3(0.42, 0.44, 0.38), e);
	ROUGHNESS = mix(0.06, 0.9, e);
	SPECULAR = 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((n2 - 0.5) * 0.6, 0.0, (n - 0.5) * 0.6, 0.0)).xyz);
}

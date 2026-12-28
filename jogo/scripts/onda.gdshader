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
	return perfil + (n * 1.2 + n2 * 0.55) * forte;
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
	vec2 q = pl.xz + vec2(0.0, pl.y * 0.7);
	float n = texture(ruido, q * 0.55 + vec2(0.0, -TIME * 1.1)).r;
	float n2 = texture(ruido, q * 1.7 + vec2(TIME * 0.3, -TIME * 1.7)).r;
	float n3 = texture(ruido, q * 4.6 + vec2(-TIME * 0.5, -TIME * 2.3)).r;
	float rede = n * 0.45 + n2 * 0.33 + n3 * 0.22;
	float crista = smoothstep(1.35, 2.3, pl.y);
	float e = smoothstep(0.50, 0.60, rede + crista * 0.10 + espuma * 0.02) * espuma;
	ALBEDO = mix(vec3(0.045, 0.052, 0.034) * (0.6 + n), vec3(0.40, 0.41, 0.34) * (0.45 + 0.9 * n3), e);
	ROUGHNESS = mix(0.10, 0.95, e);
	SPECULAR = 0.4;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((n2 - 0.5) * 1.1, (n3 - 0.5) * 0.9, (n - 0.5) * 1.1, 0.0)).xyz);
}

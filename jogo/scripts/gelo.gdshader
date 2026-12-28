shader_type spatial;
// O lago gelado. COLOR.r: grossura. Grosso e branco de neve; fino e escuro, e deixa ver o que esta embaixo.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 trincas[10];         // x, z, raio, forca
uniform vec3 ceu : source_color = vec3(0.34, 0.42, 0.50);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float fio(vec2 p, float larg) {
	float n = texture(ruido, p).r;
	return 1.0 - smoothstep(0.0, larg, abs(n - 0.5));
}

void fragment() {
	vec2 p = wp.xz;
	float m = texture(manchas, p * 0.045).g * 0.6 + texture(manchas, p * 0.21).b * 0.4;
	float neve = smoothstep(0.42, 0.62, COLOR.r + (m - 0.5) * 0.55);
	float veia = max(fio(p * 0.020, 0.010), fio(p * 0.052 + 0.37, 0.012) * 0.7);
	float bolha = smoothstep(0.62, 0.72, texture(manchas, p * 0.55).r) * 0.35;
	float racha = 0.0;
	for (int i = 0; i < 10; i++) {
		vec4 a = trincas[i];
		if (a.w > 0.0) {
			vec2 d = p - a.xy;
			float r = length(d);
			float ang = atan(d.y, d.x);
			float torto = 2.2 * (texture(ruido, vec2(r * 0.16 + ang * 0.03, floor((ang + 3.1416) * 1.75) * 0.13 + a.x * 0.1)).r - 0.5);
			float raio = abs(fract((ang + 3.1416) * 1.75 + torto * 1.3) - 0.5) * r;
			float anel = abs(fract(r * 0.9 + torto) - 0.5);
			float k = smoothstep(a.z, a.z * 0.6, r) * a.w;
			racha = max(racha, max(smoothstep(0.045, 0.012, raio), smoothstep(0.05, 0.02, anel) * 0.55 * step(0.5, texture(ruido, vec2(floor((ang + 3.1416) * 1.75) * 0.21, floor(r * 0.9 + torto + 0.5) * 0.17 + a.y * 0.07)).r) * step(1.4, a.w * 2.0)) * k);
		}
	}
	vec3 escuro = mix(vec3(0.004, 0.018, 0.028), vec3(0.018, 0.052, 0.070), m);
	vec3 branco = vec3(0.56, 0.62, 0.68) * (0.78 + 0.42 * m);
	vec3 c = mix(escuro, branco, neve);
	c = mix(c, vec3(0.50, 0.62, 0.68), veia * 0.55 * (1.0 - neve * 0.85));
	c = mix(c, vec3(0.42, 0.55, 0.60), bolha * 0.6 * (1.0 - neve));
	c = mix(c, vec3(0.80, 0.90, 0.95), racha);
	vec3 olhar = normalize(CAMERA_POSITION_WORLD - wp);
	float fr = pow(1.0 - max(olhar.y, 0.0), 4.0);
	ALBEDO = c;
	EMISSION = ceu * fr * 0.40 * (1.0 - neve);
	ALPHA = clamp(mix(0.52 + fr * 0.42, 1.0, max(neve, max(veia * 0.6, racha))), 0.0, 1.0);
	ROUGHNESS = mix(0.34, 0.95, neve);
	SPECULAR = 0.2 * neve;
	float dx = texture(manchas, p * 0.21 + vec2(0.01, 0.0)).b - texture(manchas, p * 0.21 - vec2(0.01, 0.0)).b;
	float dz = texture(manchas, p * 0.21 + vec2(0.0, 0.01)).b - texture(manchas, p * 0.21 - vec2(0.0, 0.01)).b;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-dx * neve, 1.0, -dz * neve)), 0.0)).xyz);
}

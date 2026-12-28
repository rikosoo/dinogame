shader_type spatial;
// Chao de mata que ja queimou: carvao, cinza clara em manchas e brasas que respiram nas rachaduras. COLOR.r: estrada. COLOR.g: perto do fogo.
uniform sampler2D folhas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D folhas_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terra : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float forca = 1.0;
uniform float queimou = -100000.0;   // ao norte deste z o capim ainda esta seco e inteiro
uniform vec3 faixas = vec3(0.0);     // z das faixas queimadas na frente do fogo
uniform vec3 queimadas = vec3(0.0);  // quanto de cada faixa ja virou cinza
varying vec3 pw;
void vertex() { pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = pw.xz;
	vec2 q = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p;
	vec4 g = texture(manchas, p * 0.031);
	vec4 m = texture(manchas, p * 0.17);
	vec4 f = texture(manchas, q * 0.62);
	vec3 fc = mix(texture(folhas, p * 0.42).rgb, texture(folhas, q * 0.37).rgb, smoothstep(0.42, 0.58, texture(manchas, p * 0.09).b));
	vec3 tc = texture(terra, p * 0.33).rgb;
	float estrada = clamp(COLOR.r + (m.g - 0.5) * 0.5, 0.0, 1.0);
	float l = dot(fc, vec3(0.4, 0.4, 0.2));
	vec3 c = mix(vec3(l) * vec3(0.30, 0.26, 0.24), fc * vec3(0.55, 0.40, 0.32), smoothstep(0.48, 0.66, g.g));
	c = mix(c, vec3(0.24, 0.225, 0.215) * (0.55 + 0.9 * f.g), smoothstep(0.52, 0.66, g.r * 0.5 + m.g * 0.5) * 0.65);
	c = mix(c, tc * vec3(0.95, 0.72, 0.58), estrada * 0.80);
	float borda = (g.g - 0.5) * 5.0 + (m.r - 0.5) * 2.0;
	float preto = smoothstep(-0.8, 0.8, p.y - queimou + borda);
	for (int i = 0; i < 3; i++) preto = max(preto, queimadas[i] * (1.0 - smoothstep(3.4, 4.6, abs(p.y - faixas[i]) + borda * 0.5)));
	vec3 seco = tc * vec3(2.1, 1.45, 0.62) * (0.7 + 0.7 * g.g) + vec3(0.05, 0.032, 0.012) * m.g;
	c = mix(mix(seco, tc * vec3(1.15, 0.85, 0.62), estrada * 0.8), c, preto);
	float quente = exp(-max(0.0, p.y - queimou) * 0.09);
	float veia = 1.0 - smoothstep(0.0, 0.055, abs(f.r - 0.5));
	float acesa = smoothstep(0.50, 0.66, m.b * 0.55 + g.b * 0.45 + COLOR.g * 0.16 + (queimou > -99999.0 ? quente * 0.22 - 0.03 : 0.0)) * preto * (1.0 - estrada);
	float sopro = 0.55 + 0.45 * sin(TIME * 1.4 + g.a * 30.0 + m.r * 9.0);
	ALBEDO = c * (1.0 - veia * acesa * 0.7);
	EMISSION = vec3(1.0, 0.20, 0.025) * veia * acesa * sopro * 1.9 * forca;
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(folhas_n, p * 0.42).rgb;
	NORMAL_MAP_DEPTH = 1.0;
}

shader_type spatial;
// Chao da mata: folhas caidas, terra e musgo em manchas; na trilha, terra pisada com pocas.
uniform sampler2D folhas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D folhas_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terra : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terra_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 reflexo : source_color = vec3(0.16, 0.27, 0.29);
varying vec3 pw;
void vertex() { pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = pw.xz;
	vec2 q = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p;
	vec4 g = texture(manchas, p * 0.031);
	vec4 m = texture(manchas, p * 0.17);
	float troca = smoothstep(0.42, 0.58, texture(manchas, p * 0.09).b);      // alterna dois angulos: nao repete
	vec3 fc = mix(texture(folhas, p * 0.42).rgb, texture(folhas, q * 0.37).rgb, troca);
	vec3 fn = mix(texture(folhas_n, p * 0.42).rgb, texture(folhas_n, q * 0.37).rgb, troca);
	vec3 tc = texture(terra, p * 0.33).rgb * vec3(1.45, 1.35, 1.25);
	vec3 tn = texture(terra_n, p * 0.33).rgb;
	float trilha = COLOR.r;
	float cobre = smoothstep(0.34, 0.52, g.r * 0.5 + m.g * 0.5 + 0.10 - trilha * 0.20 + (fc.r - 0.2) * 0.35);
	vec3 c = mix(tc, fc * 1.15, cobre);
	vec3 n = mix(tn, fn, cobre);
	float verde = smoothstep(0.55, 0.68, g.g * 0.6 + m.b * 0.4) * (1.0 - trilha);
	c = mix(c, vec3(0.085, 0.125, 0.045) * (0.6 + 0.9 * m.a), verde * 0.75);
	float umido = smoothstep(0.42, 0.60, g.b * 0.55 + m.r * 0.45 + trilha * 0.10);
	float poca = smoothstep(0.60, 0.635, g.b * 0.45 + m.r * 0.55 + trilha * 0.055 - (1.0 - trilha) * 0.06);
	c *= mix(1.0, 0.62, umido);
	ALBEDO = mix(c, c * 0.35, poca);
	ROUGHNESS = mix(mix(0.92, 0.55, umido), 0.06, poca);
	NORMAL_MAP = mix(n, vec3(0.5, 0.5, 1.0), poca * 0.97);
	NORMAL_MAP_DEPTH = 1.1;
	SPECULAR = 0.45;
	// a poca devolve o ceu: mais forte olhando de raspao
	float raspao = pow(1.0 - clamp(dot(normalize(VIEW), normalize(NORMAL)), 0.0, 1.0), 3.0);
	EMISSION = reflexo * poca * (0.10 + 0.90 * raspao);
}

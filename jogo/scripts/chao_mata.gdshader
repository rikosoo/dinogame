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
	float nivel = g.b * 0.45 + m.r * 0.55 + trilha * 0.055 - (1.0 - trilha) * 0.06;
	float poca = smoothstep(0.592, 0.640, nivel);
	float fundo = smoothstep(0.612, 0.675, nivel);                         // rasa na beira: ainda se veem as folhas
	float beira = smoothstep(0.565, 0.600, nivel) * (1.0 - poca);          // terra encharcada em volta
	c *= mix(1.0, 0.62, umido) * mix(1.0, 0.45, beira);
	c = mix(c, mix(c * 0.50, vec3(0.010, 0.015, 0.014), fundo), poca);
	ALBEDO = c;
	ROUGHNESS = mix(mix(mix(0.92, 0.55, umido), 0.28, beira), 0.05, poca);
	// ondas miudas de vento
	vec2 v1 = p * 0.55 + vec2(TIME * 0.035, TIME * 0.021);
	vec2 v2 = p * 1.35 - vec2(TIME * 0.050, -TIME * 0.033);
	vec2 onda = (vec2(texture(manchas, v1).r, texture(manchas, v1 + 0.37).g) + vec2(texture(manchas, v2).b, texture(manchas, v2 + 0.61).r) - 1.0) * 0.5;
	NORMAL_MAP = mix(n, vec3(0.5 + onda * 0.16, 1.0), poca * (0.75 + 0.25 * fundo));
	NORMAL_MAP_DEPTH = 1.1;
	SPECULAR = mix(0.45, 0.75, poca);
	// a poca devolve o ceu cortado pelos pinheiros: de perto se ve o ceu, de longe a mata escura
	vec3 olho = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	vec3 r = normalize(vec3(olho.x + onda.x * 0.22, abs(olho.y) + onda.y * 0.16, olho.z + onda.y * 0.22));
	float lado = atan(r.z, r.x) + dot(p, vec2(0.11, -0.09));               // o deslocamento faz as copas andarem com voce
	float pinho = abs(fract(lado * 2.3) - 0.5) * 2.0;                       // duas filas de pinheiros em ponta
	float pinho2 = abs(fract(lado * 4.1 + 0.3) - 0.5) * 2.0;
	float dente = (texture(manchas, vec2(lado * 1.7, r.y * 2.2)).g - 0.5) * 0.30;
	float copa = max(1.05 * (1.0 - pinho * 1.25), 0.62 * (1.0 - pinho2)) + 0.10 + dente;
	float ceu = smoothstep(copa - 0.03, copa + 0.05, r.y);
	float raspao = pow(1.0 - clamp(abs(olho.y), 0.0, 1.0), 2.0);
	EMISSION = reflexo * poca * (0.25 + 0.75 * fundo) * mix(0.07, 0.80 + onda.x * 0.5, ceu) * (0.24 + 0.60 * raspao);
}

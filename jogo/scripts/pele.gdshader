shader_type spatial;
// Pele de dinossauro: escamas em dois tamanhos, dorso escuro, ventre claro, umidade e lama nas pernas.
uniform vec3 cor : source_color = vec3(0.32, 0.29, 0.24);
uniform float escala = 1.0;
uniform float aspereza = 0.5;
uniform float lama = 1.0;         // altura da lama nas pernas, em metros
uniform sampler2D escamas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
// pele propria: textura e pintura por vertice (R sombra, G lama, B sangue seco)
uniform bool pintada = false;
uniform sampler2D cor_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float fino = 0.0;          // escamas miudas por cima da textura propria
uniform sampler2D escamas_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying float cima;
varying float alto;
void vertex() {
	cima = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	alto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
}
void fragment() {
	if (pintada) {
		vec4 v = COLOR;
		vec4 mm = texture(manchas, UV * 6.0 / (escala * escala * escala));
		vec3 p = texture(cor_tex, UV * escala).rgb;
		p = mix(vec3(dot(p, vec3(0.33))), p, 1.15) * cor * 2.0 * v.r * 1.15 * (0.80 + 0.4 * mm.a);
		vec3 rn = texture(relevo_tex, UV * escala).rgb;
		if (fino > 0.0) {
			vec2 u = UV * 15.0;
			vec3 e = texture(escamas, u).rgb;
			vec3 d = texture(escamas_n, u).rgb;
			vec3 d2 = texture(escamas_n, UV * 37.0 + 0.3).rgb;
			p *= mix(1.0, 0.45 + 1.9 * e.g, 0.65 * fino);
			rn = vec3(rn.xy * 0.45 + 0.275 + (d.xy - 0.5) * 0.85 * fino + (d2.xy - 0.5) * 0.45 * fino, 1.0);
		}
		p = mix(p, vec3(0.070, 0.053, 0.038) * (0.7 + 0.6 * mm.g), v.g * 0.85);
		p = mix(p, vec3(0.085, 0.008, 0.006), v.b * 0.80);
		ALBEDO = p;
		ROUGHNESS = clamp(mix(aspereza + (mm.r - 0.5) * 0.4, 0.28, max(v.b * 0.8, v.g * mm.b)), 0.22, 1.0);
		NORMAL_MAP = rn;
		NORMAL_MAP_DEPTH = 1.6;
		SPECULAR = 0.5;
		RIM = 0.25;
		RIM_TINT = 0.4;
	} else {
	vec3 e = texture(escamas, UV * escala).rgb;
	vec3 g = texture(escamas, UV * escala * 0.37 + 0.3).rgb;
	vec4 m = texture(manchas, UV * escala * 0.5);
	vec3 c = cor * 3.3 * e * mix(vec3(0.75), g * 1.7, 0.55);
	c *= mix(1.25, 0.62, smoothstep(-0.5, 0.8, cima));
	float barro = (1.0 - smoothstep(lama * 0.35, lama, alto + (m.g - 0.5) * lama)) * 0.7;
	c = mix(c, vec3(0.075, 0.058, 0.042), barro);
	ALBEDO = c;
	ROUGHNESS = clamp(aspereza + (m.r - 0.5) * 0.5 - (e.r - 0.5) * 0.15, 0.22, 1.0);
	NORMAL_MAP = mix(texture(relevo, UV * escala).rgb, texture(relevo, UV * escala * 0.37 + 0.3).rgb, 0.4);
	NORMAL_MAP_DEPTH = 1.5;
	SPECULAR = 0.5;
	RIM = 0.25;
	RIM_TINT = 0.4;
	}
}

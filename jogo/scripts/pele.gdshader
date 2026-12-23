shader_type spatial;
// Pele de dinossauro: escamas em dois tamanhos, dorso escuro, ventre claro, umidade e lama nas pernas.
uniform vec3 cor : source_color = vec3(0.32, 0.29, 0.24);
uniform float escala = 1.0;
uniform float aspereza = 0.5;
uniform float lama = 1.0;         // altura da lama nas pernas, em metros
uniform sampler2D escamas : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
varying float cima;
varying float alto;
void vertex() {
	cima = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	alto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - MODEL_MATRIX[3].y;
}
void fragment() {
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

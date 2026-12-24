shader_type spatial;
// O chao da cidade: asfalto rachado, calcada de placas, meio-fio pintado no desenho, praca de terra e capim.
uniform sampler2D concreto : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concreto_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mato : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 praca = vec4(8.0, -13.0, 44.0, 34.0);
uniform float cruza = -20.0;
varying vec3 pw;
void vertex() { pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = pw.xz;
	float av = abs(p.x) - 5.0;
	float cr = abs(p.y - cruza) - 4.0;
	float d = min(av, cr);                                   // < 0 no asfalto
	vec4 m = texture(manchas, p * 0.06);
	vec4 f = texture(manchas, p * 0.37);
	vec3 t = texture(concreto, p * 0.22).rgb;
	vec3 asf = t * vec3(0.20, 0.20, 0.21) * (0.7 + 0.6 * m.g);
	float racha = smoothstep(0.03, 0.0, abs(m.b - 0.5) - 0.004) * 0.8 + smoothstep(0.03, 0.0, abs(texture(manchas, p * 0.13).r - 0.48) - 0.003) * 0.7;
	vec3 marca = vec3(0.48, 0.45, 0.36) * smoothstep(0.30, 0.55, f.g + 0.2);
	float faixa = step(abs(p.x), 0.09) * step(0.5, fract(p.y / 5.0)) * step(1.5, cr);
	float dz = abs(abs(p.y - cruza) - 6.2);
	faixa = max(faixa, step(dz, 1.1) * step(fract(p.x / 1.25), 0.5) * step(av, -0.4));
	asf = mix(asf, marca, faixa * 0.75);
	vec2 placa = abs(fract(p / 1.4) - 0.5);
	vec3 cal = t * vec3(0.44, 0.42, 0.38) * (0.75 + 0.4 * m.r) * mix(1.0, 0.45, smoothstep(0.475, 0.49, max(placa.x, placa.y)));
	vec3 meio = t * vec3(0.55, 0.53, 0.48);
	float w = fwidth(d);
	vec3 c = mix(asf, meio, smoothstep(-w, w, d));
	c = mix(c, cal, smoothstep(0.22 - w, 0.22 + w, d));
	c *= 1.0 - 0.5 * smoothstep(0.30, 0.0, abs(d + 0.15));
	c = mix(c, texture(mato, p * 0.5).rgb * vec3(0.7, 0.85, 0.55), clamp(racha * (0.6 + 0.6 * m.g), 0.0, 0.85));
	vec2 q = max(praca.xy + 2.0 - p, p - praca.zw + 2.0);
	float na = 1.0 - smoothstep(-1.2, 0.4, max(q.x, q.y) + (f.r - 0.5) * 1.6);
	c = mix(c, texture(mato, p * 0.3).rgb * vec3(0.80, 0.85, 0.55), na);
	float sujo = smoothstep(0.50, 0.66, texture(manchas, p * 0.045 + 0.3).g);
	c = mix(c, texture(mato, p * 0.27).rgb * vec3(0.62, 0.56, 0.38), sujo * 0.7);
	float poca = smoothstep(0.655, 0.69, m.r + (f.r - 0.5) * 0.06) * (1.0 - na);
	ALBEDO = c * mix(1.0, 0.35, poca);
	ROUGHNESS = mix(0.88, 0.05, poca);
	NORMAL_MAP = mix(texture(concreto_n, p * 0.22).rgb, vec3(0.5, 0.5, 1.0), poca);
	SPECULAR = mix(0.3, 0.6, poca);
}

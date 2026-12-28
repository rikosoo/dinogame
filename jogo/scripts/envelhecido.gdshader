shader_type spatial;
// Um so material para paredes, piso, moveis e entulho: a mesma umidade, o mesmo musgo e a mesma
// sujeira passam de um objeto ao outro, e por isso tudo parece ter envelhecido junto.
uniform sampler2D base : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relevo : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D base2 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D musgo_t : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 cor : source_color = vec3(1.0);
uniform vec3 tinta : source_color = vec3(0.30, 0.40, 0.37);
uniform float aspereza = 0.8;
uniform float metalico = 0.0;
uniform float escala = 0.42;
uniform int tipo = 0;             // 0 objeto, 1 parede de dentro, 2 piso, 3 parede de fora
uniform float musgo = 1.0;
uniform float chao = 0.0;
uniform vec3 buraco = vec3(0.4, 0.0, -0.5);
varying vec3 pw;
varying vec3 nw;

void vertex() {
	pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nw = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec4 tri(sampler2D t, vec3 p, vec3 w) {
	return texture(t, p.zy) * w.x + texture(t, p.xz) * w.y + texture(t, vec2(p.x, -p.y)) * w.z;
}

void fragment() {
	vec3 w = pow(abs(nw), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 p = pw * escala;
	vec4 m = tri(manchas, pw * 0.16, w);
	vec4 f = tri(manchas, pw * 0.71, w);
	vec3 c = tri(base, p, w).rgb * cor;
	vec3 n = tri(relevo, p, w).rgb;
	float r = aspereza;
	float perto = 1.0 - smoothstep(1.5, 6.5, distance(pw.xz, buraco.xz));
	if (tipo == 1) {
		// azulejo ate 1,55 m, faixa escura, tinta que descasca e mostra o concreto
		float alto = smoothstep(1.55, 1.56, pw.y);
		vec3 conc = tri(base2, p, w).rgb;
		float casca = smoothstep(0.50, 0.54, m.b + (f.a - 0.5) * 0.22 + perto * 0.10);
		vec3 pintura = tinta * (0.82 + 0.36 * f.g) * (0.75 + 0.5 * conc.g);
		vec3 cima = mix(pintura, conc * 0.95, casca);
		cima *= 1.0 - 0.45 * smoothstep(0.0, 0.05, casca) * (1.0 - smoothstep(0.05, 0.5, casca));
		c = mix(c, cima, alto);
		n = mix(n, vec3(0.5, 0.5, 1.0), alto * 0.75);
		r = mix(0.38, 0.86, alto);
		c *= mix(1.0, 0.35, smoothstep(1.52, 1.55, pw.y) * (1.0 - smoothstep(1.62, 1.65, pw.y)));
		// escorridos vindos do teto
		vec4 esc = tri(manchas, pw * vec3(0.9, 0.07, 0.9), w);
		c *= 1.0 - 0.6 * smoothstep(0.50, 0.72, esc.r) * smoothstep(1.0, 4.4, pw.y);
		c *= mix(0.45, 1.0, smoothstep(0.0, 0.7, pw.y + (f.r - 0.5)));
	}
	if (tipo == 3) {
		float h = pw.y - chao;
		float casca = smoothstep(0.47, 0.51, m.b + (f.a - 0.5) * 0.22);
		c = mix(tinta * (0.75 + 0.4 * f.g) * (0.7 + 0.6 * c.g), c, casca);
		vec4 esc = tri(manchas, pw * vec3(0.7, 0.05, 0.7), w);
		c *= 1.0 - 0.7 * smoothstep(0.46, 0.66, esc.r) * smoothstep(0.3, 4.7, h);
		c *= mix(0.4, 1.0, smoothstep(0.0, 1.0, h + (f.r - 0.5)));
	}
	if (tipo == 4) {
		// concreto de galeria: escorridos do teto e o limo escuro ate onde a agua chega (chao = essa altura)
		vec4 esc = tri(manchas, pw * vec3(0.8, 0.045, 0.8), w);
		c *= 1.0 - 0.55 * smoothstep(0.44, 0.68, esc.r) * (1.0 - w.y);
		float limo = 1.0 - smoothstep(-0.10, 0.12, pw.y - chao - (f.r - 0.5) * 0.35);
		c = mix(c, c * vec3(0.50, 0.60, 0.46), limo * (1.0 - 0.5 * w.y));
		c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.10, abs(pw.y - chao - 0.04 - (f.r - 0.5) * 0.12))) * (1.0 - w.y);
		r = mix(r, 0.34, limo * 0.8);
	}
	float umido = smoothstep(0.46, 0.62, m.r + perto * 0.16);
	if (tipo == 2) {
		c *= mix(1.0, 0.58, umido);
		float poca = smoothstep(0.55, 0.60, m.r + perto * 0.13 + (f.r - 0.5) * 0.05);
		r = mix(mix(r, 0.45, umido), 0.04, poca);
		n = mix(n, vec3(0.5, 0.5, 1.0), poca * 0.96);
		c = mix(c, c * 0.5, poca);
		c *= 0.8 + 0.4 * f.a;
	} else {
		c *= mix(1.0, 0.62, umido * 0.8);
		r = mix(r, r * 0.6, umido);
	}
	// musgo: gosta de cima, de pe de parede e de perto do buraco
	float cima_ = clamp(nw.y, 0.0, 1.0);
	float g = m.g * 0.62 + f.g * 0.38 + perto * 0.17 + (tipo == 2 ? -0.05 : cima_ * 0.12) + (tipo == 1 ? 0.13 * (1.0 - smoothstep(0.0, 0.9, pw.y)) : 0.0) + (tipo == 3 ? 0.18 * (1.0 - smoothstep(0.0, 1.6, pw.y - chao)) : 0.0);
	float mu = smoothstep(0.60, 0.70, g + (f.a - 0.5) * 0.12) * musgo * (tipo == 1 && nw.y < -0.5 ? 0.3 : 1.0);
	vec3 verde = tri(musgo_t, pw * 0.8, w).rgb * vec3(1.1, 1.9, 0.85) * (0.6 + 0.8 * f.a);
	ALBEDO = mix(c, verde, mu);
	ROUGHNESS = mix(r, 0.95, mu);
	METALLIC = metalico * (1.0 - mu);
	SPECULAR = 0.5;
	// normal em espaco do mundo a partir do triplanar
	vec3 t = n * 2.0 - 1.0;
	vec3 a = abs(nw);
	vec3 q = a.y > a.x && a.y > a.z ? vec3(t.x, 0.0, -t.y) : (a.x > a.z ? vec3(0.0, t.y, t.x) : vec3(t.x, t.y, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(nw + q * mix(0.8, 0.3, mu)), 0.0)).xyz);
}

shader_type spatial;
// Um predio inteiro em uma caixa: andares, janelas, cortinas fechadas, portas de aco no terreo e a chuva de vinte anos.
uniform sampler2D base : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D musgo_t : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform vec3 tom : source_color = vec3(0.6, 0.55, 0.48);
instance uniform vec3 caixa = vec3(10.0, 9.0, 10.0);
instance uniform float semente = 0.0;
varying vec3 pw;
varying vec3 pl;
varying vec3 nl;
void vertex() { pw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; pl = VERTEX + caixa * 0.5; nl = NORMAL; }
float h(vec2 p) { return fract(sin(dot(p + semente, vec2(127.1, 311.7))) * 43758.5453); }
float faixa(float x, float a, float b, float s) { return smoothstep(a - s, a + s, x) * (1.0 - smoothstep(b - s, b + s, x)); }
void fragment() {
	bool lado = abs(nl.x) > 0.5;
	float larg = lado ? caixa.z : caixa.x;
	vec2 q = vec2(lado ? pl.z : pl.x, pl.y);
	vec2 mundo = vec2(lado ? pw.z : pw.x, pw.y);
	vec4 m = texture(manchas, mundo * 0.11 + semente);
	vec3 c = texture(base, mundo * 0.35).rgb * tom * 1.5;
	c *= 0.80 + 0.45 * m.g;
	float casca = smoothstep(0.60, 0.64, m.b + (texture(manchas, mundo * 0.6).a - 0.5) * 0.20);
	c = mix(c, c * vec3(0.62, 0.56, 0.52) + vec3(0.02, 0.012, 0.008), casca);
	float r = 0.9;
	float cols = max(1.0, floor(larg / 2.7));
	float n = floor(max(1.0, (caixa.y - 0.7) / 3.2));
	float alto = (caixa.y - 0.7) / n;
	vec2 g = vec2(q.x / (larg / cols), q.y / alto);
	vec2 id = floor(g);
	vec2 f = fract(g);
	float s = 0.012 + fwidth(g.x) * 0.7;
	float sy = 0.010 + fwidth(g.y) * 0.7;
	if (nl.y > 0.5) {
		c = vec3(0.10, 0.10, 0.09);
	} else if (id.y < n) {
		float k = h(id + (lado ? 17.0 : 3.0) + nl.x * 5.0 + nl.z * 9.0);
		if (id.y < 0.5) {              // terreo: portas de aco baixadas, uma ou outra de madeira
			float vao = faixa(f.x, 0.10, 0.90, s) * (1.0 - smoothstep(0.76 - sy, 0.76 + sy, f.y));
			float onda = 0.5 + 0.5 * sin(q.y * 42.0);
			vec3 aco = mix(vec3(0.20, 0.22, 0.21), tom * 0.45, step(0.5, k)) * (0.65 + 0.45 * onda * (1.0 - smoothstep(0.02, 0.2, fwidth(q.y) * 4.0)));
			aco = mix(aco, vec3(0.23, 0.10, 0.05), 0.75 * smoothstep(0.52, 0.72, texture(manchas, mundo * vec2(0.5, 0.2)).r));
			c = mix(c * 0.85, aco, vao);
			c *= 1.0 - 0.55 * vao * smoothstep(0.66, 0.76, f.y);
			r = mix(r, 0.55, vao);
			float letreiro = faixa(f.y, 0.82, 0.96, sy) * step(0.55, h(vec2(id.x, 4.0))) * faixa(f.x, 0.06, 0.94, s);
			c = mix(c, vec3(0.16, 0.10, 0.07) * (0.6 + k), letreiro);
		} else {
			float mold = faixa(f.x, 0.22, 0.78, s) * faixa(f.y, 0.22, 0.84, sy);
			float vid = faixa(f.x, 0.27, 0.73, s) * faixa(f.y, 0.28, 0.80, sy);
			float cruz = max(faixa(f.x, 0.485, 0.515, s * 0.6), faixa(f.y, 0.60, 0.625, sy * 0.6)) * vid;
			c = mix(c, tom * 0.95, mold * 0.7);
			vec3 v = vec3(0.018, 0.026, 0.032);
			float cortina = step(0.34, k) * step(k, 0.88);
			vec3 pano = mix(vec3(0.21, 0.19, 0.16), vec3(0.17, 0.13, 0.11), fract(k * 13.0)) * (0.7 + 0.3 * sin(q.x * 34.0 + k * 9.0));
			v = mix(v, pano * 0.7, cortina);
			v *= 0.45 + 0.75 * smoothstep(0.80, 0.55, f.y);
			c = mix(c, v, vid);
			c = mix(c, vec3(0.20, 0.18, 0.15), cruz);
			r = mix(r, 0.12, vid * (1.0 - cruz));
			c *= 1.0 - 0.5 * faixa(f.x, 0.22, 0.78, 0.05) * smoothstep(0.02, 0.22, f.y) * (1.0 - smoothstep(0.20, 0.22, f.y)) * m.r;
		}
		c *= 1.0 - 0.35 * (1.0 - smoothstep(0.0, 0.03, f.y));
	}
	if (nl.y < 0.5) {
		float esc = texture(manchas, mundo * vec2(0.5, 0.035) + semente).r;
		c *= 1.0 - 0.55 * smoothstep(0.48, 0.70, esc) * smoothstep(0.0, caixa.y, q.y + 1.0);
		float verde = smoothstep(0.60, 0.80, texture(manchas, mundo * vec2(0.09, 0.05) + semente * 1.7).g + 0.20 * (1.0 - smoothstep(0.0, 3.5, q.y)));
		c = mix(c, texture(musgo_t, mundo * 0.6).rgb * vec3(0.55, 0.75, 0.40), verde * 0.6);
		r = mix(r, 0.95, verde);
		c *= mix(0.45, 1.0, smoothstep(0.0, 0.9, q.y));
	}
	ALBEDO = c;
	ROUGHNESS = r;
	SPECULAR = mix(0.25, 0.6, 1.0 - r);
}

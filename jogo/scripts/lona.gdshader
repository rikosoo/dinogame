shader_type spatial;
render_mode cull_disabled;
// A lona prateada por dentro: amassada, com o fogo do outro lado e o vulto do que passa correndo.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float fogo = 0.0;            // 0 frio, 1 o fogo em cima
uniform float clara = 0.0;           // as que ficaram no chao: vistas de fora
uniform float vulto = -1.0;          // 0 a 1: um animal cruza de um lado a outro
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	vec2 p = vec2(lp.z * 0.32, lp.y * 0.4 + lp.x * 0.32);
	float a = texture(ruido, p * 0.9).r;
	float b = texture(ruido, p * 2.7 + 0.3).r;
	float dobra = abs(a - 0.5) * 1.6 + abs(b - 0.5) * 0.9;
	float lingua = texture(ruido, vec2(p.x * 0.8, p.y * 0.6 + TIME * 0.55)).r;
	float brilho = fogo * (0.35 + 1.5 * smoothstep(0.42, 0.70, lingua)) * (0.75 + 0.25 * sin(TIME * 17.0 + a * 9.0));
	float x = lp.z - mix(-2.6, 2.6, vulto);
	float corpo = 1.0 - smoothstep(0.75, 1.05, length(vec2(x * 1.7, (lp.y - 0.84) * 4.4)));
	float rabo = (1.0 - smoothstep(0.03, 0.11, abs(lp.y - 0.88 - x * -0.10))) * step(-1.9, x) * step(x, 0.0);
	float cabeca = 1.0 - smoothstep(0.10, 0.17, length(vec2((x - 0.58) * 0.6, lp.y - 0.98)));
	float perna = (1.0 - smoothstep(0.05, 0.12, abs(x - 0.35 * sin(TIME * 22.0) * (0.8 - lp.y)))) * step(lp.y, 0.80);
	float sombra = step(0.0, vulto) * step(vulto, 1.0) * max(max(corpo, rabo), max(cabeca, perna));
	ALBEDO = mix(vec3(0.34, 0.35, 0.37), vec3(0.72, 0.73, 0.76), clara) * (0.55 + dobra) * (1.0 - 0.92 * sombra);
	EMISSION = vec3(1.0, 0.34, 0.07) * brilho * 0.55 * (0.35 + dobra) * (1.0 - 0.94 * sombra);
	METALLIC = 0.55 * (1.0 - clara);
	ROUGHNESS = 0.42;
}

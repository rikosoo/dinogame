shader_type spatial;
render_mode cull_disabled;
// Folhagem: balanca com o vento, escura na base e clara na ponta, e deixa passar a luz de tras.
uniform vec3 cor : source_color = vec3(0.13, 0.23, 0.13);
uniform vec3 ponta : source_color = vec3(0.24, 0.32, 0.13);
uniform float altura = 1.0;       // onde a folha ja esta na cor da ponta
uniform float aspereza = 0.6;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
instance uniform float vento = 1.0;
uniform vec2 sopro = vec2(0.0);      // para onde o vento leva, na planicie
varying vec3 pw;
varying float sobe;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = w.y - o.y;
	float rajada = 0.55 + 0.45 * sin(TIME * 0.45 + o.x * 0.05 + o.z * 0.04);
	float f = min(h * h, h * 1.2) * 0.035 * vento * rajada;
	vec3 d = vec3(sin(TIME * 1.5 + o.x * 0.7 + w.y * 0.6), 0.0, cos(TIME * 1.2 + o.z * 0.8 + w.x * 0.5)) * min(f, 0.16);
	d += vec3(sin(TIME * 4.3 + w.x * 5.0), cos(TIME * 5.1 + w.z * 5.0), 0.0) * 0.006 * vento * clamp(h, 0.0, 1.0);
	float onda = 0.5 + 0.5 * sin(dot(o.xz, sopro) * 0.35 - TIME * 2.6);
	d.xz += sopro * min(h * h, h) * (0.10 + 0.32 * onda);
	VERTEX += inverse(mat3(MODEL_MATRIX)) * d;
	pw = w;
	sobe = clamp(h / altura, 0.0, 1.0);
}
void fragment() {
	vec4 m = texture(manchas, pw.xz * 0.9 + pw.y * 0.37);
	vec4 g = texture(manchas, pw.xz * 0.045);
	vec3 c = mix(cor * 0.45, mix(cor, ponta, sobe * 0.6), 0.25 + 0.75 * sobe);
	c *= COLOR.rgb * (0.65 + 0.7 * m.a);
	c = mix(c, c * vec3(1.55, 1.05, 0.55), smoothstep(0.52, 0.70, m.g * 0.6 + g.b * 0.4) * 0.7);      // folhas secas
	ALBEDO = c;
	ROUGHNESS = aspereza + 0.25 * (m.r - 0.5);
	SPECULAR = 0.35;
	BACKLIGHT = c * 0.9;
}

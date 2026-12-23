shader_type spatial;
render_mode cull_disabled;
// Penas: haste clara, barbas finas e borda gasta. Cor no vertice; o alfa diz quanto a pena se levanta na ameaca.
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
instance uniform float ericar : hint_range(0.0, 1.0) = 0.0;
varying float raiz;
void vertex() {
	VERTEX += NORMAL * COLOR.a * ericar * 0.075;
	raiz = UV.y;
}
void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	vec4 m = texture(manchas, UV * vec2(0.6, 0.25) + COLOR.rg * 3.0);
	float forma = mix(0.80, 1.0, smoothstep(0.0, 0.25, UV.y)) * sqrt(max(0.0, 1.0 - pow(max(0.0, (UV.y - 0.55) / 0.45), 2.2)));
	float barba = sin((UV.y * 34.0 - x * 9.0) * 3.1416);
	float falha = smoothstep(0.62, 0.80, texture(manchas, vec2(UV.y * 1.7 - x * 0.35, COLOR.r * 9.0)).r) * 0.35 * x;
	ALPHA = step(x + falha + barba * 0.05 * x, forma);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float perto = 1.0 - smoothstep(4.0, 14.0, length(VERTEX));
	float haste = (1.0 - smoothstep(0.03, 0.10, x)) * (1.0 - UV.y * 0.7);
	vec3 c = COLOR.rgb * (0.75 + 0.5 * m.g);
	c *= 1.0 + barba * 0.20 * perto;
	c = mix(c, c * 1.9 + 0.012, haste * 0.6 * perto);
	c *= mix(0.45, 1.05, smoothstep(0.0, 0.65, raiz));       // sombra de uma pena sobre a outra
	ALBEDO = c;
	ROUGHNESS = 0.62 + barba * 0.08 * perto;
	SPECULAR = 0.35;
	RIM = 0.35;
	RIM_TINT = 0.6;
	BACKLIGHT = c * 0.7;
}

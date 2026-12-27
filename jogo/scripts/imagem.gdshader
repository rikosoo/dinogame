shader_type canvas_item;
// Acabamento: nitidez leve, sombras frias e luzes quentes, borda escura e grao de filme.
uniform sampler2D tela : hint_screen_texture, filter_linear;
uniform float forca = 1.0;
uniform float brilho = 1.0;
uniform float contraste = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 u = SCREEN_UV;
	vec2 d = u - 0.5;
	vec2 px = SCREEN_PIXEL_SIZE;
	float r2 = dot(d, d);
	vec2 ab = d * r2 * 0.006 * forca;
	vec3 c = vec3(texture(tela, u + ab).r, texture(tela, u).g, texture(tela, u - ab).b);
	vec3 b = (texture(tela, u + vec2(px.x, 0)).rgb + texture(tela, u - vec2(px.x, 0)).rgb + texture(tela, u + vec2(0, px.y)).rgb + texture(tela, u - vec2(0, px.y)).rgb) * 0.25;
	c = max(c + (c - b) * 0.30 * forca, 0.0);
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c *= mix(vec3(1.0), mix(vec3(0.94, 1.0, 1.06), vec3(1.06, 1.0, 0.93), smoothstep(0.05, 0.55, l)), forca);
	c *= 1.0 - smoothstep(0.16, 0.62, r2) * 0.75 * forca;
	c += (h(u * 917.0 + fract(TIME) * 13.0) - 0.5) * 0.028 * forca * (1.0 - l * 0.6);
	c = pow(max(c, 0.0), vec3(1.0 / brilho));
	c = clamp((c - 0.35) * contraste + 0.35, 0.0, 1.0);
	COLOR = vec4(c, 1.0);
}

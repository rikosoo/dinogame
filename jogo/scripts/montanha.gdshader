shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
// Silhuetas distantes: a base some na nevoa, o topo recorta o ceu.
uniform vec3 nevoa : source_color;
uniform vec3 rocha : source_color;
uniform float base = 5.0;
uniform float topo = 120.0;
uniform vec4 cobre = vec4(0.0);     // uma nuvem na frente: cor e quanto
varying float h;
varying float longe;
void vertex() { h = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y; longe = COLOR.r; }
void fragment() {
	float k = smoothstep(base, topo, h) * mix(0.95, 0.45, longe);
	ALBEDO = mix(mix(nevoa, rocha, k), cobre.rgb, cobre.a);
}

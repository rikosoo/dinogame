shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;
// O mar de nuvens visto de cima, clareado pela lua. Perto da rocha ele fica ralo.
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
uniform vec4 cobre = vec4(0.0);
uniform vec3 escuro : source_color = vec3(0.075, 0.150, 0.160);
uniform vec3 claro : source_color = vec3(0.30, 0.46, 0.47);
uniform vec3 horizonte : source_color = vec3(0.075, 0.185, 0.195);
uniform vec3 lua_dir = vec3(-0.22, 0.42, -1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float onda(vec2 p) {
	return textureLod(manchas, p * 0.0012 + TIME * 0.0004, 2.0).b * 0.60 + textureLod(manchas, p * 0.0041 - TIME * 0.0006, 2.0).g * 0.28 + textureLod(manchas, p * 0.013 + TIME * 0.0009, 2.5).b * 0.12;
}
void fragment() {
	vec2 p = wp.xz;
	float h = onda(p);
	vec2 l = normalize(lua_dir.xz);
	float s = (h - onda(p + l * 16.0)) * 3.0;
	float k = clamp(smoothstep(0.25, 0.75, h) * 0.60 + s + 0.26, 0.0, 1.0);
	float d = length(p - CAMERA_POSITION_WORLD.xz);
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	float brilho = pow(max(dot(normalize(v.xz), l), 0.0), 6.0);
	vec3 c = mix(escuro, claro, k) * (0.75 + 0.7 * brilho);
	ALBEDO = mix(c, horizonte * (0.9 + brilho * 0.5), smoothstep(160.0, 620.0, d));
	ALBEDO = mix(ALBEDO, cobre.rgb, cobre.a);
	ALPHA = smoothstep(0.0, 26.0, d) * mix(0.75, 1.0, k);
}

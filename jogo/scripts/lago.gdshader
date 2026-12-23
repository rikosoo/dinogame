shader_type spatial;
render_mode cull_disabled;
// Agua parada e escura. Cada passo dentro dela abre um anel: aneis = (x, z, inicio, forca).
uniform sampler2D ondas : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D fundo_tela : hint_depth_texture, filter_nearest;
uniform vec3 cor : source_color = vec3(0.020, 0.032, 0.030);
uniform vec4 aneis[12];
uniform float agora = 0.0;
uniform vec3 horizonte : source_color = vec3(0.075, 0.185, 0.195);
uniform vec3 alto : source_color = vec3(0.008, 0.022, 0.032);
uniform vec3 lua_dir = vec3(-0.22, 0.42, -1.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 n = (texture(ondas, wp.xz * 0.05 + vec2(TIME * 0.004, -TIME * 0.006)).xy - 0.5) * 0.10
		+ (texture(ondas, wp.xz * 0.21 + vec2(-TIME * 0.010, TIME * 0.007)).xy - 0.5) * 0.05;
	float crista = 0.0;
	for (int i = 0; i < 12; i++) {
		vec4 a = aneis[i];
		float t = agora - a.z;
		if (a.w > 0.0 && t < 5.0) {
			vec2 d = wp.xz - a.xy;
			float r = length(d);
			float frente = t * 1.9;
			float k = a.w * exp(-t * 0.9) * exp(-pow((r - frente) * 1.1, 2.0));
			float o = sin((r - frente) * 7.0) * k;
			n += d / max(r, 0.05) * o * 0.42;
			crista += max(o, 0.0);
		}
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.y)), 0.0)).xyz);
	float z = texture(fundo_tela, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, z, 1.0);
	float fundura = max(0.0, VERTEX.z - v.z / v.w);
	ALBEDO = cor + vec3(0.05, 0.07, 0.07) * crista;
	// o ceu e a lua refletidos: a cena nao tem mapa de reflexo
	vec3 nm = normalize(vec3(n.x, 1.0, n.y));
	vec3 olhar = normalize(wp - CAMERA_POSITION_WORLD);
	vec3 rf = reflect(olhar, nm);
	rf.y = abs(rf.y);
	float fr = 0.10 + 0.90 * pow(1.0 - max(dot(-olhar, nm), 0.0), 4.0);
	vec3 ceu = mix(horizonte, alto, pow(smoothstep(0.0, 0.65, rf.y), 0.6));
	float l = max(dot(normalize(rf), normalize(lua_dir)), 0.0);
	EMISSION = (ceu * 1.15 + vec3(0.62, 0.84, 0.88) * (pow(l, 900.0) * 5.0 + pow(l, 60.0) * 0.12)) * clamp(fr * 1.4, 0.0, 1.0);
	ALPHA = clamp(smoothstep(0.0, 0.9, fundura) * 0.96, 0.0, 1.0);
	ROUGHNESS = 0.07;
	METALLIC = 0.1;
	SPECULAR = 0.2;
}

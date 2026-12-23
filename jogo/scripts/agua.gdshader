shader_type spatial;
uniform sampler2D ondas : hint_normal, repeat_enable, filter_linear_mipmap;
uniform vec3 fundo : source_color = vec3(0.10, 0.15, 0.14);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 n1 = texture(ondas, wp.xz * 0.055 + vec2(0.0, -TIME * 0.022)).xy - 0.5;
	vec2 n2 = texture(ondas, wp.xz * 0.17 + vec2(TIME * 0.012, -TIME * 0.05)).xy - 0.5;
	vec2 n = (n1 + n2 * 0.7) * mix(0.42, 0.10, smoothstep(15.0, 160.0, length(VERTEX)));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(n.x, 1.0, n.y)), 0.0)).xyz);
	ALBEDO = fundo;
	ROUGHNESS = 0.08;
	METALLIC = 0.15;
	SPECULAR = 0.65;
}

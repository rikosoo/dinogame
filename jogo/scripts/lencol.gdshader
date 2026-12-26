shader_type spatial;
render_mode unshaded, cull_disabled;
// O lencol do teatro: pano escuro quando a maquina para; com a manivela, luz quente e a sombra da figura.
uniform sampler2D figura : filter_linear_mipmap, repeat_disable;
uniform sampler2D outra : filter_linear_mipmap, repeat_disable;
uniform float luz = 0.0;
uniform float desliza = 0.0;
uniform float tem_figura = 0.0;
uniform float tem_outra = 0.0;
varying vec3 onda;
void vertex() {
	float solto = 1.0 - UV.y;
	VERTEX.z += 0.07 * sin(VERTEX.x * 2.3 + TIME * 1.1) * (1.0 - solto) + 0.03 * sin(VERTEX.y * 3.0 + TIME * 0.7);
	onda = VERTEX;
}
float sombra(sampler2D t, vec2 uv) {
	return uv.x < 0.0 || uv.x > 1.0 ? 0.0 : textureLod(t, uv, 1.0).a;
}
void fragment() {
	vec2 uv = FRONT_FACING ? UV : vec2(UV.x, UV.y);
	uv += 0.004 * vec2(sin(TIME * 9.0), cos(TIME * 7.3));
	float dobra = 0.88 + 0.12 * sin(onda.x * 5.0 + sin(onda.y * 1.4) * 1.3);
	float pisca = 0.90 + 0.10 * sin(TIME * 43.0) * sin(TIME * 17.0);
	float claro = smoothstep(0.95, 0.25, length((UV - 0.5) * vec2(1.35, 1.25)));
	float s = max(sombra(figura, uv - vec2(desliza, 0.0)) * tem_figura, sombra(outra, uv) * tem_outra);
	float suja = 0.72 + 0.28 * sin(UV.x * 9.0 + sin(UV.y * 7.0) * 2.0) * sin(UV.y * 5.0 + 1.3) - 0.35 * smoothstep(0.75, 1.0, UV.y);
	vec3 pano = vec3(0.0125, 0.0165, 0.0165) * dobra * suja;
	vec3 aceso = vec3(1.0, 0.72, 0.40) * 1.25 * claro * pisca * dobra;
	ALBEDO = mix(pano, mix(aceso, vec3(0.035, 0.02, 0.012), s * 0.96), luz);
}

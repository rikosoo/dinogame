shader_type fog;
// Bancos de nevoa que escorrem pelo campo e se acumulam nas partes baixas.
uniform sampler3D ruido : repeat_enable, filter_linear;
uniform float densidade = 0.058;
uniform float base = -0.5;
uniform float altura = 3.6;
const float FORCA = 1.65;            // a neblina do jogo inteiro: sobe ou desce tudo junto
uniform vec3 cor : source_color = vec3(0.50, 0.80, 0.80);

void fog() {
	vec3 v = vec3(TIME * 0.35, 0.0, TIME * 0.18);
	float grande = texture(ruido, (WORLD_POSITION + v) * vec3(0.011, 0.02, 0.011)).r;
	float fino = texture(ruido, (WORLD_POSITION + v * 1.8) * vec3(0.045, 0.07, 0.045)).r;
	float banco = smoothstep(0.33, 0.70, grande * 0.75 + fino * 0.25);
	float baixo = exp(-max(WORLD_POSITION.y - base, 0.0) / altura);
	DENSITY = densidade * FORCA * banco * baixo;
	ALBEDO = cor;
}

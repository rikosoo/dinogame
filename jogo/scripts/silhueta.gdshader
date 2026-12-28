shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_always, shadows_disabled;
// Um vulto na nevoa: escuro em cima, desfeito perto do chao. A luz so risca o contorno.
uniform vec3 cor = vec3(0.012, 0.030, 0.034);
uniform vec3 nevoa = vec3(0.10, 0.27, 0.28);
uniform float forca = 1.0;
uniform float chao = 0.0;
varying float alto;

void vertex() {
	alto = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float h = clamp((alto - chao) / 3.2, 0.0, 1.0);
	float borda = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = mix(nevoa, cor, smoothstep(0.0, 0.8, h)) + nevoa * borda * 0.15;
	ALPHA = forca * mix(0.35, 0.97, smoothstep(0.0, 0.45, h));
}

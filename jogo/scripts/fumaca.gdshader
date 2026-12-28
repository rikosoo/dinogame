shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Um rolo de fumaca: quadro virado para a camera, borda de ruido, clareado por baixo pelo fogo.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform vec3 cor : source_color = vec3(0.17, 0.135, 0.12);
uniform vec3 brasa : source_color = vec3(0.62, 0.24, 0.08);
uniform float forca = 1.0;
varying float fase;
varying float longe;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	fase = fract(sin(dot(vec2(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y), vec2(12.9898, 78.233))) * 43758.5453);
	float r = length(MODEL_MATRIX[0].xyz) * (0.92 + 0.12 * sin(TIME * 0.5 + fase * 6.0));
	vec3 v = CAMERA_POSITION_WORLD - c;
	longe = length(v);
	vec3 f = normalize(v + vec3(0.0001));
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), f));
	vec3 cima = cross(f, lado);
	vec3 p = c + (lado * (UV.x - 0.5) - cima * (UV.y - 0.5)) * r;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	vec2 q = UV - 0.5;
	float t = TIME * 0.035;
	float a = texture(ruido, UV * 0.45 + vec2(fase + t, fase * 2.0 + t * 1.6)).r;
	float b = texture(ruido, UV * 1.10 + vec2(-t * 1.4, t * 2.4 + fase)).r;
	float n = a * 0.65 + b * 0.35;
	float d = length(q) * 2.0;
	float m = smoothstep(1.0, 0.25, d + (0.5 - n) * 0.9);
	ALBEDO = mix(cor * (0.55 + 0.9 * n), brasa, smoothstep(0.45, 1.05, UV.y + (n - 0.5) * 0.5) * 0.40);
	ALPHA = m * 0.60 * forca * smoothstep(0.6, 3.2, longe);
}

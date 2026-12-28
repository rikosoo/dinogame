shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Uma lingua de fogo: um quadro que gira para a camera, com o desenho todo feito de ruido que sobe.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float forca = 1.0;        // 0 apagada, 1 acesa
varying float fase;
varying float longe;

void vertex() {
	vec3 c = MODEL_MATRIX[3].xyz;
	float larg = length(MODEL_MATRIX[0].xyz);
	float alto = length(MODEL_MATRIX[1].xyz) * forca;
	fase = fract(sin(dot(c.xz, vec2(12.9898, 78.233))) * 43758.5453);
	vec3 v = CAMERA_POSITION_WORLD - c;
	longe = length(v);
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), v + vec3(0.0001)));
	float h = 1.0 - UV.y;
	float vento = (textureLod(ruido, vec2(TIME * 0.13 + fase, c.x * 0.02), 0.0).r - 0.5) * 0.55 * h * h;
	vec3 p = c + lado * ((UV.x - 0.5) * larg + vento * alto) + vec3(0.0, h * alto * (0.85 + 0.3 * fase), 0.0);
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
}

void fragment() {
	float h = 1.0 - UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float t = TIME * (0.9 + 0.3 * fase) + fase * 17.0;
	float a = texture(ruido, vec2(UV.x * 0.55 + fase * 3.0, UV.y * 0.50 + t * 0.62)).r;
	float b = texture(ruido, vec2(UV.x * 1.30 - fase, UV.y * 0.95 + t * 1.05)).r;
	float n = a * 0.62 + b * 0.38;
	float torto = x + (a - 0.5) * 1.1 * h;
	float corpo = 1.0 - abs(torto) * (0.85 + 1.5 * h * h);
	float f = corpo + (n - 0.5) * 2.1 - h * 1.05 + 0.10;
	float fio = smoothstep(0.02, 0.42, f);
	float miolo = smoothstep(0.35, 1.05, f);
	vec3 cor = mix(vec3(0.85, 0.085, 0.010), vec3(1.0, 0.34, 0.045), smoothstep(0.05, 0.45, f));
	cor = mix(cor, vec3(1.0, 0.78, 0.34), miolo);
	ALBEDO = cor * mix(1.6, 2.3, miolo);
	ALPHA = fio * smoothstep(0.0, 0.07, h) * smoothstep(1.0, 0.93, abs(x)) * smoothstep(0.4, 1.4, longe) * smoothstep(0.0, 0.15, forca);
}

shader_type sky;
// O ceu de um incendio: o clarao no horizonte e a fumaca que tapa o resto.
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap;
uniform float forca = 1.0;
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec2 p = EYEDIR.xz / (y + 0.22);
	float a = textureLod(ruido, p * 0.10 + vec2(TIME * 0.0035, TIME * 0.0050), 0.0).r;
	float b = textureLod(ruido, p * 0.27 + vec2(-TIME * 0.0050, TIME * 0.0090), 0.0).r;
	float n = a * 0.62 + b * 0.38;
	float norte = 0.70 + 0.30 * -EYEDIR.z;
	float clarao = exp(-y * 5.2) * norte * (0.94 + 0.06 * sin(TIME * 2.3) + 0.04 * sin(TIME * 7.1));
	vec3 c = mix(vec3(0.030, 0.018, 0.016), vec3(0.150, 0.062, 0.032), smoothstep(0.35, 0.68, n));
	c = mix(c, vec3(1.00, 0.33, 0.070), clarao * forca * (0.45 + 0.75 * n));
	c = mix(c, vec3(0.020, 0.013, 0.012), smoothstep(0.52, 0.72, n) * smoothstep(0.03, 0.30, y) * 0.65);
	COLOR = c;
}

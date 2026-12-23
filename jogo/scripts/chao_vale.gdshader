shader_type spatial;
// Grama nas partes planas, rocha em camadas nos paredoes, areia perto da agua.
uniform sampler2D grama : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rocha : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float laje = 0.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = VERTEX; wn = NORMAL; }
void fragment() {
	vec3 nn = normalize(wn);
	if (laje > 0.5) nn = normalize((INV_VIEW_MATRIX * vec4(cross(dFdy(VERTEX), dFdx(VERTEX)), 0.0)).xyz) * vec3(1.0, 1.0, 1.0);
	nn.y = abs(nn.y);
	vec3 g = texture(grama, wp.xz * 0.23).rgb * mix(0.8, 1.25, texture(grama, wp.xz * 0.021).g * 4.0) * COLOR.rgb;
	float lum = dot(g, vec3(0.4, 0.5, 0.1));
	float seco = smoothstep(0.35, 0.75, texture(rocha, wp.xz * 0.008).r * 0.6 + texture(grama, wp.xz * 0.017).g * 2.0);
	g = mix(g, lum * mix(vec3(1.0, 1.95, 0.45), vec3(1.9, 1.85, 0.6), seco), COLOR.a);
	vec3 b = pow(abs(nn), vec3(4.0));
	b /= b.x + b.y + b.z;
	vec3 r = texture(rocha, wp.zy * 0.11).rgb * b.x + texture(rocha, wp.xz * 0.11).rgb * b.y + texture(rocha, wp.xy * 0.11).rgb * b.z;
	float ond = texture(rocha, wp.xz * 0.013).r * 5.0;
	float cam = smoothstep(0.2, 0.8, texture(rocha, vec2(ond * 0.01, wp.y * 0.045 + ond * 0.02)).g * 1.4);
	r *= mix(vec3(0.62, 0.50, 0.40), vec3(1.25, 1.02, 0.80), cam) * (0.85 + 0.16 * sin(wp.y * 2.3 + ond * 3.0));
	float plano = smoothstep(0.66, 0.84, nn.y + (texture(rocha, wp.xz * 0.07).g - 0.3) * 0.25);
	vec3 areia = r * vec3(1.05, 0.95, 0.8);
	if (laje > 0.5) g = r;
	g = mix(areia, g, smoothstep(-0.35, 0.25, wp.y + (texture(grama, wp.xz * 0.05).g - 0.15) * 1.5));
	ALBEDO = mix(r, g, plano);
	ROUGHNESS = mix(1.0, 0.45, smoothstep(0.0, -0.5, wp.y));
	SPECULAR = 0.25;
}

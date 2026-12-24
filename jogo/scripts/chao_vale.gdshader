shader_type spatial;
// Grama nas partes planas, rocha em camadas nos paredoes, areia perto da agua.
uniform sampler2D grama : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rocha : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float laje = 0.0;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
uniform float neve = 0.0;         // neve velha nas partes planas, em manchas
uniform float penhasco = 0.0;     // 1: rocha viva, com fendas em pe e quebras deitadas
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
	if (penhasco > 0.5) {
		vec2 q = abs(nn.x) > abs(nn.z) ? wp.zy : wp.xy;
		q += (texture(rocha, wp.xz * 0.05 + wp.yy * 0.03).rg - 0.3) * 2.2;
		float a1 = texture(manchas, q * vec2(0.060, 0.016)).g;
		float a2 = texture(manchas, q * vec2(0.21, 0.070) + 0.37).b;
		float a3 = texture(manchas, q * vec2(0.022, 0.13) + 0.11).g;
		float alt = a1 * 0.45 + a2 * 0.25 + a3 * 0.30;
		float fenda = smoothstep(0.36, 0.60, alt);
		r = mix(r, vec3(dot(r, vec3(0.33))), 0.55) * mix(0.38, 2.1, fenda) * (0.7 + 0.6 * a2);
		vec3 px = dFdx(VERTEX);
		vec3 py = dFdy(VERTEX);
		vec3 n0 = NORMAL;
		vec3 r1 = cross(py, n0);
		vec3 r2 = cross(n0, px);
		float det = dot(px, r1);
		float k = 2.2 * smoothstep(60.0, 12.0, -VERTEX.z) * (1.0 - smoothstep(0.7, 0.9, nn.y));
		NORMAL = normalize(abs(det) * n0 - k * sign(det) * (dFdx(alt) * r1 + dFdy(alt) * r2));
	}
	float plano = smoothstep(0.66, 0.84, nn.y + (texture(rocha, wp.xz * 0.07).g - 0.3) * 0.25);
	vec3 areia = r * vec3(1.05, 0.95, 0.8);
	if (laje > 0.5) g = r;
	g = mix(areia, g, smoothstep(-0.35, 0.25, wp.y + (texture(grama, wp.xz * 0.05).g - 0.15) * 1.5));
	ALBEDO = mix(r, g, plano);
	if (neve > 0.0) {
		float m = texture(manchas, wp.xz * 0.018).g * 0.6 + texture(manchas, wp.xz * 0.11).b * 0.28 + texture(grama, wp.xz * 0.5).g * 0.25 + texture(grama, wp.xz * 1.7).g * 0.45;
		float cai = min(neve, 1.0) * smoothstep(0.40, 0.52, m + max(neve - 1.0, 0.0) * 0.2) * smoothstep(0.62, 0.86, nn.y);
		ALBEDO = mix(ALBEDO, vec3(0.50, 0.57, 0.64) * (0.86 + 0.28 * texture(rocha, wp.xz * 0.6).g), cai);
	}
	ROUGHNESS = mix(1.0, 0.45, smoothstep(0.0, -0.5, wp.y));
	SPECULAR = 0.25;
}

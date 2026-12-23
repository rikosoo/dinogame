shader_type sky;
uniform vec3 horizonte : source_color = vec3(0.075, 0.155, 0.165);
uniform vec3 alto : source_color = vec3(0.008, 0.022, 0.032);
uniform vec3 lua_dir = vec3(0.0, 0.4, -1.0);
uniform sampler2D lua_tex : source_color, filter_linear_mipmap;
uniform sampler2D manchas : repeat_enable, filter_linear_mipmap;
float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 c = mix(horizonte, alto, pow(smoothstep(0.0, 0.65, y), 0.6));
	c = mix(vec3(0.075, 0.185, 0.195), c, smoothstep(0.0, 0.55, y));     // a nevoa sobe no horizonte
	float d = dot(EYEDIR, normalize(lua_dir));
	c += horizonte * (pow(max(d, 0.0), 14.0) * 1.3 + pow(max(d, 0.0), 160.0) * 2.0);
	vec2 q = vec2(atan(EYEDIR.x, EYEDIR.z), EYEDIR.y) * 170.0;
	float e = h21(floor(q));
	c += vec3(0.55, 0.7, 0.75) * step(0.9965, e) * smoothstep(0.42, 0.10, length(fract(q) - 0.5)) * smoothstep(0.22, 0.7, y) * 0.6;
	// lua com crateras, atras de nuvens finas que passam devagar
	vec3 l = normalize(lua_dir);
	vec3 dx = normalize(cross(vec3(0.0, 1.0, 0.0), l));
	vec3 dy = cross(l, dx);
	vec2 lu = vec2(dot(EYEDIR, dx), -dot(EYEDIR, dy)) / 0.052;
	vec4 lt = textureLod(lua_tex, lu * 0.5 + 0.5, 0.0);
	float na_lua = d > 0.0 && max(abs(lu.x), abs(lu.y)) < 0.98 ? lt.a : 0.0;
	c = mix(c, lt.rgb * vec3(1.35, 1.55, 1.50), na_lua);
	vec2 nu = EYEDIR.xz / (y + 0.16);
	float n = textureLod(manchas, nu * 0.055 + TIME * 0.0009, 0.0).b * 0.6 + textureLod(manchas, nu * 0.19 + TIME * 0.0016, 0.0).g * 0.4;
	float nuvem = smoothstep(0.47, 0.72, n) * smoothstep(0.02, 0.25, y);
	c = mix(c, horizonte * (0.42 + 2.6 * pow(max(d, 0.0), 22.0)), nuvem * 0.75);
	COLOR = c;
}

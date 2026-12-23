shader_type sky;
uniform vec3 horizonte : source_color = vec3(0.075, 0.155, 0.165);
uniform vec3 alto : source_color = vec3(0.008, 0.022, 0.032);
uniform vec3 lua_dir = vec3(0.0, 0.4, -1.0);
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
	c = mix(c, vec3(1.5, 1.75, 1.65), smoothstep(0.99955, 0.9997, d));
	COLOR = c;
}

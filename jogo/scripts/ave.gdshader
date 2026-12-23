shader_type spatial;
render_mode unshaded, cull_disabled;
void vertex() { VERTEX.y += abs(VERTEX.x) * sin(TIME * 7.0 + INSTANCE_CUSTOM.x * 40.0) * 0.55; }
void fragment() { ALBEDO = vec3(0.05, 0.045, 0.045); }

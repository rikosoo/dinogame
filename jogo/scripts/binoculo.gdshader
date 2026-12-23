shader_type canvas_item;
uniform float proporcao = 1.78;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(proporcao, 1.0);
	float d = min(length(p - vec2(-0.24, 0.0)), length(p - vec2(0.24, 0.0)));
	COLOR = vec4(0.0, 0.0, 0.0, smoothstep(0.40, 0.445, d));
}

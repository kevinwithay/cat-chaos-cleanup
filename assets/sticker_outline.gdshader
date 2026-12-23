shader_type canvas_item;
// Soft cream die-cut edge so small items lift off a busy room. Presentation only; item art is untouched.
uniform vec4 edge : source_color = vec4(1.0, 0.985, 0.91, 1.0);
uniform float width = 5.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float a = 0.0;
	for (int i = 0; i < 12; i++) {
		float t = float(i) * 0.5236;
		a = max(a, texture(TEXTURE, UV + vec2(cos(t), sin(t)) * TEXTURE_PIXEL_SIZE * width).a);
	}
	float o = step(0.5, a);
	COLOR = vec4(mix(edge.rgb, c.rgb, c.a), max(c.a, o * edge.a));
}

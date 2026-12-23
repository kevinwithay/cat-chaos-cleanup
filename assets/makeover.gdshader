shader_type canvas_item;
// Merge Room makeover: one finished painting, shown dusty and moonlit, restored left to right as wishes land.
uniform float restored : hint_range(0.0, 1.0) = 0.0;
uniform vec2 px = vec2(320.0, 153.0); // chunky grid so the edge stays hi-bit

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 cell = floor(UV * px);
	float n = hash(cell);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 dusty = mix(vec3(g), c.rgb, 0.14) * vec3(0.50, 0.49, 0.68) + vec3(0.05, 0.03, 0.09);
	dusty += step(0.985, n) * 0.12;
	float slant = (cell.x / px.x) + (cell.y / px.y - 0.5) * 0.10;
	float edge = restored * 1.24 - 0.12;
	float k = smoothstep(0.0, 0.10, edge - slant);
	float lit = step(n * 0.98 + 0.01, k);
	float glow = smoothstep(0.045, 0.0, abs(edge - slant - 0.04)) * step(0.01, restored) * step(restored, 0.99);
	COLOR = vec4(mix(dusty, c.rgb, lit) + glow * vec3(0.30, 0.22, 0.08), c.a);
}

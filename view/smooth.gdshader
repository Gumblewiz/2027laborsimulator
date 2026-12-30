shader_type canvas_item;
// Softens the jagged edges of the painted ground: it blends along every edge it finds.

uniform sampler2D painted : hint_screen_texture, filter_linear, repeat_disable;

float luma(vec2 at) {
	return dot(texture(painted, at).rgb, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 at = SCREEN_UV;
	float a = luma(at + vec2(-0.5, -0.5) * px);
	float b = luma(at + vec2(0.5, -0.5) * px);
	float c = luma(at + vec2(-0.5, 0.5) * px);
	float d = luma(at + vec2(0.5, 0.5) * px);
	vec2 along = vec2((c + d) - (a + b), (a + c) - (b + d));
	float low = min(min(a, b), min(c, d));
	float high = max(max(a, b), max(c, d));
	vec3 color = texture(painted, at).rgb;
	if (high - low > 0.02) {
		along = clamp(along / (min(abs(along.x), abs(along.y)) + 0.008), vec2(-6.0), vec2(6.0)) * px;
		vec3 near = 0.5 * (texture(painted, at + along * -0.1667).rgb + texture(painted, at + along * 0.1667).rgb);
		vec3 far = 0.5 * near + 0.25 * (texture(painted, at + along * -0.5).rgb + texture(painted, at + along * 0.5).rgb);
		float l = dot(far, vec3(0.299, 0.587, 0.114));
		color = l < low || l > high ? near : far;
	}
	COLOR = vec4(color, 1.0);
}

shader_type canvas_item;
// Cuts the painted ground down to a few shades per colour, with a dither pattern in between.

uniform sampler2D painted : hint_screen_texture, filter_nearest, repeat_disable;
uniform float shade = 12.0;

const float PATTERN[16] = float[](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

void fragment() {
	ivec2 p = ivec2(SCREEN_UV / SCREEN_PIXEL_SIZE) & ivec2(3);
	vec3 c = texture(painted, SCREEN_UV).rgb * 255.0;
	COLOR = vec4(floor(c / shade + (PATTERN[p.y * 4 + p.x] + 0.5) / 16.0) * shade / 255.0, 1.0);
}

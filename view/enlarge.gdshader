shader_type canvas_item;
// Enlarges the small canvas with hard edges, and just enough blending between two pixels
// that none of them looks wider than its neighbour.

void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 at = UV * size;
	vec2 seam = floor(at + 0.5);
	vec2 wide = max(fwidth(at), vec2(0.0001));
	at = seam + clamp((at - seam) / wide, -0.5, 0.5);
	COLOR = vec4(texture(TEXTURE, at / size).rgb, 1.0);
}

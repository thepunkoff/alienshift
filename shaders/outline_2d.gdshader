shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
// Thickness in the node's local pixels. Cost grows with the square of this value.
uniform int width : hint_range(0, 10) = 1;
// 0 = round, 1 = square, 2 = diamond
uniform int shape : hint_range(0, 2) = 0;

group_uniforms nine_patch;
// These must match the NinePatchRect's Patch Margin and Axis Stretch settings.
uniform int margin_left = 0;
uniform int margin_top = 0;
uniform int margin_right = 0;
uniform int margin_bottom = 0;
// 0 = stretch, 1 = tile, 2 = tile fit
uniform int h_mode : hint_range(0, 2) = 0;
uniform int v_mode : hint_range(0, 2) = 0;
group_uniforms;

varying vec4 modulate_color;
varying vec2 local_pos;
varying vec2 quad_uv;

void vertex() {
	modulate_color = COLOR;
	local_pos = VERTEX;
	quad_uv = UV;
}

// Same mapping Godot applies to nine-patches: node pixel -> texture pixel.
float map_axis(float p, float size, float tex_size, float begin, float end, int mode) {
	if (p < begin) {
		return p;
	}
	if (p >= size - end) {
		return tex_size - (size - p);
	}
	float dst_area = size - begin - end;
	float src_area = tex_size - begin - end;
	if (mode == 1) { // Tile
		return begin + mod(p - begin, src_area);
	}
	float ratio = (p - begin) / dst_area;
	if (mode == 2) { // Tile fit
		float count = max(1.0, floor(dst_area / max(src_area, 0.0000001) + 0.5));
		ratio = fract(ratio * count);
	}
	return begin + ratio * src_area;
}

// Alpha of the drawn nine-patch at a node position; transparent outside the node.
float alpha_at(sampler2D tex, vec2 pos, vec2 size, vec2 pixel_size) {
	if (any(lessThan(pos, vec2(0.0))) || any(greaterThanEqual(pos, size))) {
		return 0.0;
	}
	vec2 tex_size = 1.0 / pixel_size;
	vec2 texel = vec2(
		map_axis(pos.x, size.x, tex_size.x, float(margin_left), float(margin_right), h_mode),
		map_axis(pos.y, size.y, tex_size.y, float(margin_top), float(margin_bottom), v_mode)
	);
	return textureLod(tex, texel * pixel_size, 0.0).a;
}

bool in_kernel(ivec2 p, int radius, int kind) {
	if (kind == 1) {
		return true;
	}
	if (kind == 2) {
		return abs(p.x) + abs(p.y) <= radius;
	}
	float r = float(radius) + 0.5;
	return dot(vec2(p), vec2(p)) <= r * r;
}

void fragment() {
	// UV is already nine-patch mapped by Godot here.
	vec4 tex = texture(TEXTURE, UV);
	vec2 size = local_pos / quad_uv;

	float min_a = tex.a;

	for (int y = -width; y <= width; y++) {
		for (int x = -width; x <= width; x++) {
			if (!in_kernel(ivec2(x, y), width, shape)) {
				continue;
			}
			// Step across the node first, then map to the texture.
			vec2 pos = local_pos + vec2(float(x), float(y));
			min_a = min(min_a, alpha_at(TEXTURE, pos, size, TEXTURE_PIXEL_SIZE));
		}
	}

	float edge = width > 0 ? (1.0 - min_a) * outline_color.a : 0.0;
	vec3 rgb = mix(tex.rgb * modulate_color.rgb, outline_color.rgb, edge);

	COLOR = vec4(rgb, tex.a * modulate_color.a);
}
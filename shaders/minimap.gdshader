shader_type canvas_item;
// The small map: the land as it is, its alpha telling which island a point belongs to (0: sea), and over it the colour of
// whoever holds that island, strongest along its coast. See scripts/minimap.gd.
uniform sampler2D owners : filter_nearest;  // one point an island: its holder's colour, alpha 0 if nobody holds it
uniform float count = 64.0;

int isle(sampler2D t, vec2 uv) {
	return int(texture(t, clamp(uv, vec2(0.001), vec2(0.999))).a * 255.0 + 0.5);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	int i = isle(TEXTURE, UV);
	vec3 out_ = c.rgb;
	if (i > 0) {
		vec4 o = texture(owners, vec2((float(i) - 0.5) / count, 0.5));
		vec2 p = TEXTURE_PIXEL_SIZE * 1.5;
		bool edge = isle(TEXTURE, UV + vec2(p.x, 0.0)) != i || isle(TEXTURE, UV - vec2(p.x, 0.0)) != i || isle(TEXTURE, UV + vec2(0.0, p.y)) != i || isle(TEXTURE, UV - vec2(0.0, p.y)) != i;
		if (o.a > 0.5) {
			float light = dot(c.rgb, vec3(0.3, 0.55, 0.15));
			out_ = edge ? mix(o.rgb, vec3(1.0, 0.97, 0.88), 0.62) : mix(c.rgb, o.rgb * (0.72 + light * 0.7), 0.88);
		} else if (edge) {
			out_ = c.rgb * 0.8;
		}
	}
	COLOR = vec4(out_, 1.0);
}

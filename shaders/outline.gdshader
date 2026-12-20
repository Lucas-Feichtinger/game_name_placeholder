shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Pixel-art edges, drawn over the low-resolution picture by a quad in front of the camera:
// - a dark line on the near side of every silhouette (found in the depth buffer),
// - a light line on convex creases of solid shapes (found in the normal buffer): roof ridges, wall corners.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform float px_world = 0.08;   // world units per pixel, set by the camera
uniform vec3 ink = vec3(0.42, 0.36, 0.42);  // outline = colour x ink (a darker, slightly violet shade)

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float depth_at(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

vec4 normal_at(vec2 uv) {
	vec4 t = texture(normal_tex, uv);
	return vec4(normalize(t.xyz * 2.0 - 1.0), t.w);  // w: the roughness, which says what kind of surface it is
}

void fragment() {
	vec2 px = 1.0 / VIEWPORT_SIZE;
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	float d0 = depth_at(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec4 n0 = normal_at(SCREEN_UV);
	// a flat ground plane already changes depth from pixel to pixel; only bigger jumps are edges
	float gap_needed = 0.18 + px_world * 1.6;
	float gap = 0.0;
	float crease = 0.0;
	vec2 offs[4] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));
	for (int i = 0; i < 4; i++) {
		vec2 uv = SCREEN_UV + offs[i];
		float d = depth_at(uv, INV_PROJECTION_MATRIX);
		gap = max(gap, d - d0);
		vec4 n = normal_at(uv);
		if (d - d0 > -0.05 && n.w < 0.6) {
			crease = max(crease, 1.0 - dot(n0.xyz, n.xyz));
		}
	}
	bool painted = n0.w > 0.6 && n0.w < 0.8;  // a sculpted model: its edges are in its paint, only its outline is drawn
	bool foliage = n0.w > 0.8;
	if (foliage) {
		// leaves and grass: only a soft line where a crown stands clear of the ground behind it
		if (gap > gap_needed * 2.0 + 0.6) col *= 0.74;
	} else if (painted) {
		if (gap > gap_needed - 0.09) col *= ink * ink * 1.1;
	} else if (gap > gap_needed) {
		col *= ink;
	} else if (crease > 0.3 && n0.y > -0.2) {
		col *= 1.2;
	}
	ALBEDO = col;
}

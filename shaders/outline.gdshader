shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// The shadows of passing clouds and the pixel-art edges, drawn over the low-resolution picture by a quad in front of the camera:
// - a dark line on the near side of every silhouette (found in the depth buffer),
// - a light line on convex creases of solid shapes (found in the normal buffer): roof ridges, wall corners.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest;
uniform float px_world = 0.08;   // world units per pixel, set by the camera
uniform float lines = 1.0;       // 0: no edges, only the clouds
uniform float clouds = 1.0;      // how dark the shadows of the clouds are; 0: none
uniform vec3 ink = vec3(0.42, 0.36, 0.42);  // outline = colour x ink (a darker, slightly violet shade)

float corner(ivec2 c) {
	uint n = uint(c.x + 70000) * 374761393u + uint(c.y + 70000) * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	return float((n ^ (n >> 16u)) & 65535u) / 65535.0;
}

float noise(vec2 p) {
	ivec2 i = ivec2(floor(p));
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(corner(i), corner(i + ivec2(1, 0)), f.x), mix(corner(i + ivec2(0, 1)), corner(i + ivec2(1, 1)), f.x), f.y);
}

// How much cloud stands between the sun and a place, in four clean steps. SUN: how far over the ground its light runs
// while it comes down by one, so a shadow climbs a cliff or a roof where it should.
const vec2 SUN = vec2(0.847, -1.084);
float cloud_at(vec3 w) {
	vec2 p = w.xz + SUN * w.y + vec2(-1.5, 0.7) * TIME;
	p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p;  // off the grid, or wide clouds show its straight lines
	float n = noise(p * 0.021) * 0.62 + noise(p * 0.052 + 9.0) * 0.27 + noise(p * 0.13 + 4.0) * 0.11;
	return ceil(smoothstep(0.585, 0.655, n) * 4.0 - 0.2) / 4.0;
}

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
	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 at = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float d0 = -at.z / at.w;
	if (clouds > 0.0 && raw > 0.0) {
		vec3 w = (INV_VIEW_MATRIX * vec4(at.xyz / at.w, 1.0)).xyz;
		col *= mix(vec3(1.0), vec3(0.68, 0.71, 0.80), cloud_at(w) * clouds);
	}
	if (lines > 0.5) {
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
	}
	ALBEDO = col;
}

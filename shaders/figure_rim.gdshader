shader_type spatial;
render_mode skip_vertex_transform, cull_front, unshaded, shadows_disabled;
// A dark rim round a figure, one picture pixel wide; far out, where a man is a handful of pixels, there is none (user, 2026-12-23: "can they get a small outline"): the
// figure once more, a little bigger, behind itself. CUSTOM0 holds normals without edges, so that the rim has no gaps.
#include "res://shaders/figure.gdshaderinc"

void vertex() {
	vec3 at = VERTEX;
	vec3 n = CUSTOM0.xyz;
	bend(at, n, UV2.x);
	own = cloth;
	float px = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	vec3 v = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
	vec2 out_ = (MODELVIEW_MATRIX * vec4(n, 0.0)).xy;
	v.xy += out_ / max(length(out_), 0.2) * px * (1.0 - smoothstep(0.04, 0.062, px));
	VERTEX = v;
	// It throws no shadow: drawn in front of him, toward the light, it would stand him in the dark.
	POSITION = IN_SHADOW_PASS ? vec4(2.0, 2.0, 2.0, 1.0) : PROJECTION_MATRIX * vec4(v + vec3(0.0, 0.0, lift - 0.06), 1.0);
}

void fragment() {
	ALBEDO = vec3(0.022, 0.012, 0.014);
	ROUGHNESS = 0.9;
}

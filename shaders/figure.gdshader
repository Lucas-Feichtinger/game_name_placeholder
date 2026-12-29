shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled;
#include "res://shaders/figure.gdshaderinc"

void vertex() {
	vec3 at = VERTEX;
	vec3 n = NORMAL;
	bend(at, n, UV2.x);
	int t = int(UV2.y + 0.5);
	own = t == 1 ? cloth : (t == 2 ? trim : (t == 3 ? skin : (t == 4 ? hair : vec3(1.0))));
	VERTEX = (MODELVIEW_MATRIX * vec4(at, 1.0)).xyz;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(n, 0.0)).xyz);
	POSITION = PROJECTION_MATRIX * vec4(VERTEX + vec3(0.0, 0.0, IN_SHADOW_PASS ? 0.0 : lift), 1.0);
}

void fragment() {
	float id = round((1.0 - COLOR.a) * 20.0);
	vec3 base = to_linear(COLOR.rgb * own);
	if (id > 0.5) base *= texture(surfaces, vec3(UV * texel_scale, id)).rgb * 1.25;
	ALBEDO = base;
	ROUGHNESS = 0.9;  // outline.gdshader leaves it alone: it has its own rim (figure_rim.gdshader)
}

void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float band = l > 0.45 ? 1.0 : (l > 0.16 ? 0.66 : (l > 0.03 ? 0.34 : 0.0));
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}

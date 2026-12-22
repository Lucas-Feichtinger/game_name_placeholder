shader_type spatial;
render_mode specular_disabled;
// Rock formations (see Rocks): flat facets of pale limestone, each its own tone, with cracks laid out in the world, so
// no two rocks look alike. Dry grass takes hold on level tops; the foot is stained with earth.
// COLOR.r: the facet's tone, COLOR.g: height in the rock (0 foot .. 1 top). The instance colour's alpha is how bare it is.

#include "res://shaders/stone.gdshaderinc"

uniform vec3 sun_gain = vec3(1.55, 1.25, 0.92);

varying vec3 wp;
varying vec3 wn;
varying float bare;
varying float big;
varying flat float kind;
varying flat float lump;  // of which ore, 1 for copper; 0: whatever runs through here
varying flat float rich;  // 1: a lump of ore

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	bare = INSTANCE_CUSTOM.x;
	kind = INSTANCE_CUSTOM.y;
	rich = INSTANCE_CUSTOM.z;
	lump = INSTANCE_CUSTOM.w;
	big = clamp(length(MODEL_MATRIX[0].xyz) * 0.28, 1.0, 3.0);
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 p = (floor(wp * 16.0) + 0.5) / 16.0;
	vec3 c = stone_at(p, n, COLOR.r, big, int(kind + 0.5), rich, int(lump + 0.5));
	bool east = p.x > east_x;
	float tuft = vn(p.xz * 1.3 + 5.0) * 0.7 + vn(p.xz * 5.0) * 0.3;
	if (n.y > 0.72 && tuft > 0.58 + bare * 0.4) {
		c = tuft > 0.66 + bare * 0.4 ? vec3(0.776, 0.694, 0.365) : vec3(0.690, 0.604, 0.325);  // dry grass on the ledges
		if (east) c = tuft > 0.66 + bare * 0.4 ? vec3(0.549, 0.655, 0.329) : vec3(0.420, 0.545, 0.286);  // moss and fern
	} else if (COLOR.g < 0.16 + tuft * 0.16 && n.y < 0.8) {
		c = mix(c, east ? vec3(0.306, 0.376, 0.263) : vec3(0.541, 0.427, 0.314), 0.42);  // earth at the foot
	}
	if (p.y < 0.4) c = wet_foot(c, p.y, vn(p.xz * 1.6 + 11.0), vn3(p * 5.0 + 3.0));
	ALBEDO = lin(c) / sun_gain;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.5;
}

void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) / 0.588 * ATTENUATION;
	float band = l > 1.35 ? 1.12 : l > 0.80 ? 1.0 : l > 0.58 ? 0.78 : l > 0.34 ? 0.56 : l > 0.12 ? 0.38 : 0.21;  // stone never goes quite dark
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}

shader_type spatial;
render_mode ambient_light_disabled, specular_disabled, cull_disabled;
// Sculpted, hand-painted models (assets/models, made by tools/houses). Their skin holds no colours but what each spot
// is made of: which colour ramp, how light a tone of it, how much open sky it sees and which way it faces. The light
// then picks one of the ramp's seven colours, the way the icons were painted, so shade has its own hue and every
// picture pixel is one clean colour: it looks at nine spots under the pixel and takes the stuff most of them show.

uniform sampler2D looks : filter_nearest_mipmap, repeat_disable;  // r: ramp, g: tone, b: open sky
uniform sampler2D turns : filter_nearest_mipmap, repeat_disable;  // the way it faces, in the model's space
uniform sampler2D ramps : source_color, filter_nearest, repeat_disable;  // seven colours to a row
uniform float flip = 1.0;  // -1: the model is a mirror image

varying vec3 spot;         // ramp, tone, sky
varying float up;

void fragment() {
	vec2 size = vec2(textureSize(looks, 0));
	vec2 dx = dFdx(UV);
	vec2 dy = dFdy(UV);
	float lod = max(0.0, floor(log2(max(length(dx * size), length(dy * size)) / 3.0) + 0.5));
	vec3 l[9];
	vec3 n[9];
	for (int i = 0; i < 9; i++) {
		vec2 at = UV + dx * (float(i % 3) - 1.0) / 3.0 + dy * (float(i / 3) - 1.0) / 3.0;
		l[i] = textureLod(looks, at, lod).rgb;
		n[i] = textureLod(turns, at, lod).rgb * 2.0 - 1.0;
	}
	int best = 4;
	int most = 0;
	for (int i = 0; i < 9; i++) {
		int same = 0;
		for (int k = 0; k < 9; k++) {
			same += abs(l[i].r - l[k].r) < 0.002 ? 1 : 0;
		}
		if (same > most) {
			most = same;
			best = i;
		}
	}
	vec3 sum = vec3(0.0);
	vec3 way = vec3(0.0);
	for (int i = 0; i < 9; i++) {
		if (abs(l[i].r - l[best].r) < 0.002) {
			sum += l[i];
			way += n[i];
		}
	}
	sum /= float(most);
	way = normalize(way) * vec3(flip, 1.0, 1.0);
	spot = vec3(sum.r * 255.0, sum.g * 8.0 - 4.0, sum.b);
	vec3 world = normalize(mat3(MODEL_MATRIX) * way);
	up = world.y;
	NORMAL = normalize(mat3(VIEW_MATRIX) * world);
	ALBEDO = vec3(1.0);
	ROUGHNESS = 0.7;  // tells the outline pass: draw its outline, but no light lines along its edges
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		float df = dot(NORMAL, LIGHT);
		float tone = (1.45 + 0.9 * (0.5 + 0.5 * up) + 0.25 * df) * (0.45 + 0.65 * spot.z)
				+ 2.3 * sqrt(max(df, 0.0)) * ATTENUATION * (0.6 + 0.4 * spot.z) + spot.y;
		ivec2 at = ivec2(int(clamp(tone + 0.5, 0.0, 6.0)), int(spot.x + 0.5));
		DIFFUSE_LIGHT += texelFetch(ramps, at, 0).rgb;
	}
}

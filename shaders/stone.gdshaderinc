// Shared by the land and rock shaders: noise that stays exact far from the origin, and the limestone itself.
// Colours are given as they should look in full sun.

vec3 lin(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

uvec2 pcg(uvec2 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v = v ^ (v >> 16u);
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	return v ^ (v >> 16u);
}

float h2(vec2 c) {
	return float(pcg(uvec2(ivec2(floor(c)) + 70000)).x) / 4294967295.0;
}

float h3(vec3 c) {
	ivec3 i = ivec3(floor(c)) + 70000;
	return float(pcg(uvec2(i.xy) + pcg(uvec2(uint(i.z), 77u))).x) / 4294967295.0;
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

float vn3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// How close a point is to one of a family of parallel cracks, in units: `spacing` apart, wobbling, and broken off here
// and there (`gaps`: the share of it that is missing).
float joint(vec3 p, vec3 dir, float spacing, float gaps, float seed) {
	float along = dot(p, dir) / spacing + (vn3(p * 0.42 / max(1.0, spacing * 0.6) + seed) - 0.5) * 1.1;
	float k = floor(along);
	float d = abs(fract(along) - 0.5) * spacing;
	vec3 piece = vec3(k, floor(dot(p, dir.yzx) / spacing * 0.55), floor(dot(p, dir.zxy) / spacing * 0.55));
	return d + step(h3(piece + seed), gaps) * 9.0;
}

// Bedded limestone: pale tops, darker sides, patches a tone lighter or darker, long cracks along the beds and a few
// across them. p: place (snapped to pixels), n: the facet's normal, tone: the facet's own shade 0..1,
// big: how coarse the stone breaks (1 for boulders, 2 and more for whole mountainsides).
vec3 limestone(vec3 p, vec3 n, float tone, float big) {
	float up = n.y + (tone - 0.5) * 0.16;
	float patch_ = vn3(p * vec3(0.9, 2.2, 0.9) / big + 40.0) * 0.65 + vn3(p * vec3(2.6, 5.0, 2.6)) * 0.35;
	float t = up > 0.78 ? 0.0 : up > 0.42 ? 1.0 : 2.0;
	t += patch_ > 0.62 ? 0.55 : patch_ < 0.36 ? -0.5 : 0.0;
	vec3 c = t < -0.2 ? vec3(0.839, 0.808, 0.757) : t < 0.3 ? vec3(0.792, 0.757, 0.710) : t < 0.8 ? vec3(0.741, 0.706, 0.663)
		: t < 1.3 ? vec3(0.682, 0.647, 0.612) : t < 1.8 ? vec3(0.620, 0.588, 0.557) : t < 2.3 ? vec3(0.561, 0.529, 0.506) : vec3(0.502, 0.471, 0.455);
	vec3 bed = normalize(vec3(0.30, 0.92, -0.22));
	float crack = min(joint(p, bed, 1.05 * big, 0.40, 3.0), min(joint(p, normalize(vec3(0.82, -0.24, 0.5)), 1.9 * big, 0.55, 11.0), joint(p, normalize(vec3(-0.46, 0.06, 0.88)), 2.4 * big, 0.62, 23.0)));
	if (crack < 0.035) c *= 0.60;
	else if (crack < 0.09) c *= tone > 0.5 ? 1.05 : 0.91;
	float spot = h3(p * 9.0);
	if (spot > 0.985) c *= 0.86;
	return c;
}

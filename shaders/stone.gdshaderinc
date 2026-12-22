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

uniform float east_x = 1e9;  // from here on eastwards lie the Jade isles, with stone, sand and meadows of their own (Land.east_x)

// The stone of the Jade isles: blue-grey karst. Rain has run down it for ages, so everything on its faces is upright:
// pale ribs, dark wet streaks, a rusty one here and there, and moss in the shade and on every ledge.
vec3 karst(vec3 p, vec3 n, float tone, float big) {
	float up = n.y + (tone - 0.5) * 0.16;
	vec2 side = abs(n.x) > abs(n.z) ? p.zy : p.xy;
	float rib = vn(vec2(side.x * 2.6, side.y * 0.22) + 17.0) * 0.6 + vn(vec2(side.x * 6.5, side.y * 0.5) + 90.0) * 0.4;
	float mass = vn3(p * 0.7 / big + 40.0);
	float t = up > 0.78 ? 0.0 : up > 0.42 ? 0.9 : 1.9;
	t += (mass - 0.5) * 1.3 + (up < 0.7 ? (rib - 0.5) * 2.4 : 0.0);
	vec3 c = t < 0.0 ? vec3(0.776, 0.792, 0.765) : t < 0.6 ? vec3(0.702, 0.725, 0.706) : t < 1.2 ? vec3(0.616, 0.647, 0.639)
		: t < 1.8 ? vec3(0.529, 0.565, 0.569) : t < 2.4 ? vec3(0.443, 0.486, 0.498) : vec3(0.365, 0.408, 0.427);
	if (up < 0.6 && rib < 0.27) c = vec3(0.310, 0.349, 0.365);                              // a wet streak
	else if (up < 0.6 && rib > 0.70 && mass > 0.52) c = vec3(0.690, 0.588, 0.451);          // a rusty one
	float crack = min(joint(p, normalize(vec3(0.82, 0.10, 0.5)), 1.5 * big, 0.45, 11.0), joint(p, normalize(vec3(-0.46, 0.06, 0.88)), 1.7 * big, 0.5, 23.0));
	if (crack < 0.04) c *= 0.66;
	float moss = vn(p.xz * 1.1 + 3.0) * 0.45 + vn3(p * vec3(2.4, 1.5, 2.4) + 9.0) * 0.55 + n.y * 0.30;
	c *= vec3(1.03, 1.0, 0.93);
	if (moss > 0.74) c = moss > 0.86 ? vec3(0.494, 0.596, 0.306) : vec3(0.369, 0.486, 0.267);
	return c;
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

// Limestone looked at closely: thin beds, some rusty, orange and grey lichen where the sun gets to it, and stains
// below the ledges. A marble island is whiter, with blue veins; a volcanic one is built up of black lava, red cinders
// and pale pumice, one layer on the other.
vec3 greek(vec3 p, vec3 n, float tone, float big, int kind) {
	vec3 c = limestone(p, n, tone, big);
	float warp = (vn3(p * vec3(0.22, 0.5, 0.22) + 7.0) - 0.5) * 1.6;
	float y = p.y + p.x * 0.10 - p.z * 0.06 + warp;
	if (kind == 1) {
		float at = y / 0.62;
		float bed = h3(vec3(floor(at), 5.0, 9.0));
		float light = dot(c, vec3(0.45)) / 0.95;
		vec3 lava = vec3(0.455, 0.424, 0.420);
		vec3 cinder = vec3(0.580, 0.392, 0.325);
		vec3 pumice = vec3(0.745, 0.690, 0.612);
		vec3 ash = vec3(0.541, 0.463, 0.408);
		c = (bed < 0.40 ? lava : bed < 0.58 ? cinder : bed < 0.86 ? ash : pumice) * (0.62 + light * 0.52);
		if (fract(at) < 0.09) c *= 0.74;
		if (n.y > 0.8) c = mix(c, ash * 1.12, 0.55);
		if (h3(p * 6.0) > 0.965) c *= 1.28;   // bits of pumice and crystal
		return c;
	}
	if (kind == 2) {
		c = mix(c, vec3(0.855, 0.839, 0.808) * (0.52 + dot(c, vec3(0.333)) * 0.62), 0.62);
		float vein = abs(vn3(p * vec3(0.9, 1.7, 0.9) + 60.0) - 0.5) + abs(vn3(p * 3.1 + 20.0) - 0.5) * 0.18;
		if (vein < 0.045) c *= vec3(0.80, 0.85, 0.93);
	}
	if (n.y < 0.72) {
		float at = y / 0.42;
		float bed = h3(vec3(floor(at), 3.0, 1.0));
		if (fract(at) < 0.16 && bed > 0.42) c *= 0.86;
		else if (kind == 0 && bed > 0.86) c *= vec3(1.03, 0.93, 0.78);                                    // an iron bed
		vec2 side = abs(n.x) > abs(n.z) ? p.zy : p.xy;
		float run = vn(vec2(side.x * 3.4, side.y * 0.35) + 61.0);
		if (run > 0.76) c *= kind == 2 ? vec3(0.93, 0.93, 0.92) : vec3(0.95, 0.86, 0.72);                  // a stain
	}
	float crust = vn3(p * 1.7 + 80.0) * 0.6 + vn3(p * 6.0 + 15.0) * 0.4;
	if (n.y > 0.1 && crust > 0.72) c = crust > (kind == 2 ? 0.81 : 0.78) ? vec3(0.776, 0.616, 0.353) : c * vec3(0.90, 0.93, 0.84);  // lichen
	return c;
}

// Ore in the rock: bands that wind through it, swell and thin out again and break off. `ores`: 1 copper (green and blue,
// in a rusty halo), 2 tin (dark, with a metal glint), 4 marble (pure white, edged blue), 8 jade. Where an island has
// several, each keeps to its own part of it. rich: 1 for a lump of ore, lump: which one that is, from 1.
vec3 vein(vec3 c, vec3 p, vec3 n, int ores, float rich, int lump) {
	int has[4];
	int many = 0;
	for (int k = 0; k < 4; k++) {
		if ((ores & (1 << k)) != 0) has[many++] = k;
	}
	int ore = has[min(int(smoothstep(0.24, 0.76, vn(p.xz / 24.0 + 500.0)) * float(many)), many - 1)];
	if (lump > 0) ore = lump - 1;
	float light = clamp(dot(c, vec3(0.333)) / 0.66, 0.55, 1.18);
	vec3 q = p + (vn3(p * 0.9 + 90.0) - 0.5) * 0.7;
	float main_ = abs(vn3(q * vec3(0.30, 0.52, 0.30) + 310.0) - 0.5);
	float side = abs(vn3(q * vec3(0.72, 1.05, 0.72) + 340.0) - 0.5) * 0.9 + main_ * 0.42 + 0.004;  // branches, only beside the great one
	float body = smoothstep(0.42, 0.62, vn(p.xz / 9.0 + 730.0) * 0.75 + vn3(p * 0.3 + 60.0) * 0.25);  // where there is any
	float wide = mix(0.052 * body, 0.26, rich);
	float d = min(main_, side) / max(wide, 0.0001);
	if (d > 1.7 || (body < 0.05 && rich < 0.5)) return c;
	float spark = h3(p * 8.0);
	vec3 core = ore == 0 ? vec3(0.373, 0.588, 0.408) : ore == 1 ? vec3(0.306, 0.310, 0.365) : ore == 2 ? vec3(0.898, 0.875, 0.835) : vec3(0.322, 0.690, 0.506);
	vec3 rim = ore == 0 ? vec3(0.267, 0.447, 0.447) : ore == 1 ? vec3(0.541, 0.573, 0.643) : ore == 2 ? vec3(0.690, 0.722, 0.757) : vec3(0.200, 0.490, 0.369);
	vec3 halo = ore == 0 ? vec3(0.745, 0.420, 0.235) : ore == 1 ? vec3(0.620, 0.565, 0.522) : ore == 2 ? c * 1.06 : c * vec3(0.80, 0.98, 0.84);
	vec3 glint = ore == 0 ? vec3(0.945, 0.643, 0.392) : ore == 1 ? vec3(0.925, 0.949, 0.976) : ore == 2 ? vec3(0.957, 0.945, 0.918) : vec3(0.722, 0.933, 0.796);
	if (d > 1.05) return mix(c, halo * light, 0.6);
	vec3 o = d > 0.62 ? rim : core;
	if (spark > (ore == 1 ? 0.88 : 0.95)) o = glint;
	else if (spark < 0.08) o *= 0.84;
	return o * mix(light, 1.0, 0.35);
}

// Stone that stands in the sea: dark and wet as far up as the swell reaches, green weed below, a pale crust of salt above.
vec3 wet_foot(vec3 c, float y, float n1, float n2) {
	float line = 0.22 + (n1 - 0.5) * 0.16 + 0.025 * sin(TIME * 0.9 + n1 * 5.0);
	if (y < line - 0.10) return mix(c * vec3(0.50, 0.54, 0.56), vec3(0.212, 0.290, 0.180), n2 > 0.42 ? 0.65 : 0.15);
	if (y < line) return c * vec3(0.62, 0.64, 0.68);
	if (y < line + 0.07 && n2 > 0.45) return mix(c, vec3(0.86, 0.85, 0.80), 0.35);
	return c;
}

vec3 stone_at(vec3 p, vec3 n, float tone, float big, int code, float rich, int lump) {
	vec3 c = p.x > east_x ? karst(p, n, tone, big) : greek(p, n, tone, big, code % 4);
	return code < 4 ? c : vein(c, p, n, code / 4, rich, lump);
}

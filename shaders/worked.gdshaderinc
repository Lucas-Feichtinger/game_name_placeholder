// What people make of the ground: fields, yards, paving, quarry floors and roads. Included by land.gdshader.
// Nothing here follows the edges of the tiles: plots have rounded, frayed borders, and a road is a curve drawn
// through the middles of its tiles. Colours are given as they should look in full sun.

uniform sampler2D tile_map : filter_nearest, repeat_disable;   // built ground, road links, road kind
uniform int built_kind[32];    // how each built ground is drawn (TerrainChunk.WORKED)
uniform vec3 built_a[32];      // its two tones
uniform vec3 built_b[32];
uniform vec3 built_crop[32];   // what stands on it, seen from far away (black: nothing)
uniform float crop_paint = 0.0; // how far that is painted on: 0 up close, 1 before the plants themselves go

const int EARTH = 1;
const int FURROWS = 2;
const int SETTS = 3;
const int SLABS = 4;
const int BOARDS = 5;
const int FLOODED = 6;
const int BEDROCK = 7;

vec3 tile_at(ivec2 h) {
	return round(texelFetch(tile_map, clamp(h, ivec2(0), textureSize(tile_map, 0) - 1), 0).rgb * 255.0);
}

// The stone of the island a point lies on and its ores (Wild.stone_code): 0 limestone, 1 volcanic, 2 marble, + 4 x the ores.
int stone_kind(vec2 p) {
	float a = texelFetch(tile_map, clamp(ivec2(floor(p / 1.6 + 0.5)), ivec2(0), textureSize(tile_map, 0) - 1), 0).a;
	return a < 0.5 ? 0 : int(round(255.0 - a * 255.0));
}

// Which built ground a point lies on (x) and how deep in it (y: 0.5 at its border, 1 in the middle of it):
// the four tiles around it vote, the nearer ones louder. 0 for open land.
vec2 plot_at(vec2 p) {
	vec2 u = p / 1.6;
	ivec2 i = ivec2(floor(u));
	vec2 f = fract(u);
	vec4 id = vec4(tile_at(i).r, tile_at(i + ivec2(1, 0)).r, tile_at(i + ivec2(0, 1)).r, tile_at(i + ivec2(1, 1)).r);
	vec4 w = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y);
	vec2 best = vec2(0.0);
	for (int k = 0; k < 4; k++) {
		if (id[k] > 0.5) {
			float share = dot(w, vec4(equal(id, vec4(id[k]))));
			if (share > best.y) best = vec2(id[k], share);
		}
	}
	return best;
}

// How near a quarry is: 1 beside its floor, 0 from about two tiles away.
float quarry_at(vec2 p) {
	ivec2 h = ivec2(floor(p / 1.6 + 0.5));
	float near = 9.0;
	for (int y = -2; y <= 2; y++) {
		for (int x = -2; x <= 2; x++) {
			ivec2 t = h + ivec2(x, y);
			if (built_kind[int(tile_at(t).r)] == BEDROCK) near = min(near, distance(p, vec2(t) * 1.6));
		}
	}
	return clamp((3.4 - near) / 1.6, 0.0, 1.0);
}

// A face that stone has been cut from: pale and fresh, stepped down in uneven beds, with the marks of wedges and
// picks, and here and there a block still waiting to be pried out.
vec3 cut_face(vec3 p, vec3 n) {
	float along = abs(n.x) > abs(n.z) ? p.z : p.x;
	float y = p.y / 0.5 + (vn(vec2(along * 0.35, 2.0)) - 0.5) * 0.7;
	float bed = floor(y);
	float wide = 0.7 + h2(vec2(bed, 8.0)) * 0.9;
	float x = along / wide + h2(vec2(bed, 3.0)) * 5.0;
	float tone = h2(vec2(floor(x), bed) + 9.0);
	vec3 c = tone < 0.22 ? vec3(0.729, 0.675, 0.588) : tone < 0.45 ? vec3(0.800, 0.749, 0.655) : tone < 0.8 ? vec3(0.859, 0.812, 0.722) : vec3(0.910, 0.871, 0.788);
	float chip = h2(floor(vec2(along * 9.0, p.y * 6.0)));
	if (fract(y) < 0.14) c = vec3(0.588, 0.533, 0.451);
	else if (fract(x) * wide < 0.07 && tone > 0.3) c = vec3(0.647, 0.588, 0.498);
	else if (fract(y) > 0.84) c *= 1.05;
	else if (chip > 0.88) c *= 0.90;
	return c;
}

// The slabs of yards and stone roads, one pattern over the whole land so that a road runs into a yard unbroken (user,
// 2026-12-22: "more subtle, blending in with stone paths"): xy the middle of the slab a point lies in, z how far it is
// from the joint, w the slab's number 0..1.
vec4 slab_at(vec2 p) {
	float row = floor(p.y / 0.46);
	float x = p.x / 0.66 + h2(vec2(row, 71.0)) * 5.0;
	float i = floor(x);
	float l = i + (h2(vec2(i, row) + 131.0) - 0.5) * 0.4;
	float r = i + 1.0 + (h2(vec2(i + 1.0, row) + 131.0) - 0.5) * 0.4;
	if (x < l) { r = l; i -= 1.0; l = i + (h2(vec2(i, row) + 131.0) - 0.5) * 0.4; }
	else if (x >= r) { l = r; i += 1.0; r = i + 1.0 + (h2(vec2(i + 1.0, row) + 131.0) - 0.5) * 0.4; }
	float dx = (x - l) * 0.66;
	float dy = p.y - row * 0.46;
	return vec4(p.x + ((l + r) * 0.5 - x) * 0.66, (row + 0.5) * 0.46, min(dx, dy), h2(vec2(i, row) + 17.0));
}

// A slab's colour: all close to the earth beside it, its joint only a little darker and here and there grown over.
vec3 slab_tone(vec4 s, vec3 a, vec3 b, float n2, float n3, float fine) {
	vec3 c = mix(a, b, floor(s.w * 4.0) / 3.0);
	if (s.z < 0.065 * fine && n3 > 0.36) return n2 > 0.60 ? mix(b * 0.88, vec3(0.620, 0.612, 0.369), 0.45) : b * 0.88;
	if (n3 > 0.70) c *= 0.97;
	return c;
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return distance(p, a + d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

const vec2 WAYS[8] = vec2[8](vec2(1, 0), vec2(1, 1), vec2(0, 1), vec2(-1, 1), vec2(-1, 0), vec2(-1, -1), vec2(0, -1), vec2(1, -1));

// Distance to the middle line of the road in one tile, from the tile's middle: one bend where it has two ends, else
// the lines from the middle to each end, flowing into each other.
float way(vec2 o, int links) {
	int n = 0;
	vec2 a = vec2(0.0);
	vec2 b = vec2(0.0);
	float d = length(o);
	for (int k = 0; k < 8; k++) {
		if (((links >> k) & 1) == 1) {
			vec2 e = WAYS[k] * 0.8;
			float s = seg(o, vec2(0.0), e);
			float h = max(0.5 - abs(d - s), 0.0) / 0.5;
			d = n == 0 ? s : min(d, s) - h * h * 0.125;
			if (n == 0) a = e;
			else b = e;
			n++;
		}
	}
	if (n == 2) {
		d = 9.0;
		vec2 q = a;
		for (int k = 1; k <= 6; k++) {
			float t = float(k) / 6.0;
			vec2 r = (1.0 - t) * (1.0 - t) * a + t * t * b;
			d = min(d, seg(o, q, r));
			q = r;
		}
	}
	return d;
}

// The nearest road: how far its middle line is (x) and its kind (y: 1 dirt path, 2 stone road).
vec2 road_at(vec2 p) {
	p += (vec2(vn(p * 0.5 + 3.0), vn(p * 0.5 + 41.0)) - 0.5) * 0.4;  // it wanders a little
	ivec2 h = ivec2(floor(p / 1.6 + 0.5));
	vec2 best = vec2(9.0, 0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			ivec2 t = h + ivec2(x, y);
			vec3 m = tile_at(t);
			if (m.b > 0.5 && m.b < 2.5) {
				float d = way(p - vec2(t) * 1.6, int(m.g));
				if (d < best.x) best = vec2(d, m.b);
			}
		}
	}
	return best;
}

// One pixel of built ground. n2, n3: broad and fine noise; cell: the pixel; fine: 0 when zoomed too far out for joints.
vec3 built(int id, float share, vec2 p, vec2 cell, float n2, float n3, float fine) {
	int kind = built_kind[id];
	vec3 a = built_a[id];
	vec3 b = built_b[id];
	float speck = h2(cell + 211.0);
	if (kind == FURROWS) {
		float r = fract(p.y / 0.54 + (vn(p * vec2(0.5, 0.2) + 7.0) - 0.5) * 0.5);
		vec3 c = r < 0.34 ? a * 0.80 : r < 0.70 ? a : b;
		if (speck < 0.05) c = a * 0.70;                                   // clods
		else if (speck > 0.965) c = vec3(0.824, 0.718, 0.471);           // straw
		else if (speck > 0.95) c = vec3(0.706, 0.663, 0.588);            // pebbles
		return c;
	}
	if (kind == SETTS) {
		vec4 s = slab_at(p);
		vec3 earth = n2 + (n3 - 0.5) * 0.25 > 0.55 ? vec3(0.769, 0.635, 0.424) : vec3(0.827, 0.710, 0.506);
		if (plot_at(s.xy).y < 0.62 + (s.w - 0.5) * 0.36) return speck < 0.02 ? earth * 0.85 : earth;  // toward its edge slabs are missing
		vec3 c = slab_tone(s, a, b, n2, n3, fine);
		return c;
	}
	if (kind == SLABS) {
		float row = floor(p.y / 0.62);
		float x = p.x / 0.86 + h2(vec2(row, 5.0)) * 3.0;
		vec2 in_ = vec2(fract(x) * 0.86, fract(p.y / 0.62) * 0.62);
		float tone = h2(vec2(floor(x), row) + 51.0);
		vec3 c = mix(a, b, floor(tone * 3.0) / 2.0);
		if (min(in_.x, in_.y) < 0.075 * fine) c = b * 0.74;
		else if (n2 > 0.66) c *= 0.95;
		return c;
	}
	if (kind == BOARDS) {
		float row = floor(p.y / 0.3);
		float x = p.x / 2.1 + h2(vec2(row, 9.0)) * 4.0;
		vec3 c = mix(a, b, floor(h2(vec2(floor(x), row) + 87.0) * 3.0) / 2.0);
		if (fract(p.y / 0.3) < 0.24 * fine || fract(x) < 0.03 * fine) c = a * 0.62;
		else if (h2(vec2(floor(cell.x / 5.0), cell.y)) > 0.9) c *= 0.9;  // grain
		return c;
	}
	if (kind == FLOODED) {
		if (share < 0.62 + (n3 - 0.5) * 0.07) {  // a low bank of mud and grass holds the water in
			return n3 > 0.55 ? vec3(0.647, 0.553, 0.349) : share < 0.55 ? vec3(0.561, 0.604, 0.306) : vec3(0.522, 0.424, 0.271);
		}
		vec3 c = n2 + (n3 - 0.5) * 0.3 > 0.56 ? b : a;
		if (share < 0.66) c = a * 0.84;                                   // in the shade of the bank
		if (h2(vec2(floor(cell.x / 3.0), cell.y) + 31.0) > 0.975) c = vec3(0.875, 0.937, 0.894);  // sky
		return c;
	}
	if (kind == BEDROCK) {
		vec2 q = floor(p / vec2(1.15, 0.8) + vec2(0.0, 0.0));
		vec3 c = mix(a, b, floor(h2(q + 17.0) * 3.0) / 2.0);
		vec2 e = fract(p / vec2(1.15, 0.8)) * vec2(1.15, 0.8);
		if (min(e.x, e.y) < 0.065 * fine && n3 > 0.42) c = b * 0.89;       // saw and wedge cuts, worn away here and there
		if (n2 > 0.62) c = mix(c, vec3(0.871, 0.812, 0.682), 0.6);        // stone dust
		if (speck > 0.95) c *= speck > 0.975 ? 1.05 : 0.9;
		return c;
	}
	vec3 c = n2 + (n3 - 0.5) * 0.25 > 0.55 ? b : a;                       // trodden earth
	if (speck < 0.02) c *= 0.82;
	else if (speck > 0.982) c = vec3(0.847, 0.800, 0.706);
	return c;
}

// One pixel of road, or false where the road does not reach.
bool road(vec2 p, vec2 cell, float n2, float n3, float fine, inout vec3 c) {
	vec2 at = road_at(p);
	if (at.x > 0.95) return false;
	float edge = at.x + (n3 - 0.5) * 0.2 + (n2 - 0.5) * 0.12;
	float speck = h2(cell + 611.0);
	if (at.y < 1.5) {  // a dirt path: worn pale in the middle, darker at the verge
		if (edge > 0.47) {
			if (edge < 0.62 && n3 > 0.62) c = mix(c, vec3(0.655, 0.529, 0.341), 0.6);
			return false;
		}
		c = edge < 0.27 ? vec3(0.847, 0.729, 0.514) : vec3(0.749, 0.612, 0.404);
		if (n2 > 0.62 && edge < 0.36) c = vec3(0.796, 0.671, 0.459);
		if (abs(at.x - 0.17) < 0.035 && n3 < 0.62) c *= 0.93;             // two ruts, worn away here and there
		if (speck < 0.02) c *= 0.82;
		else if (speck > 0.975) c = vec3(0.816, 0.776, 0.694);
		return true;
	}
	vec4 s = slab_at(p);
	vec2 mid = road_at(s.xy);  // a slab is laid whole or not at all, so the edge is as uneven as the slabs
	if (mid.x < 0.50 + (s.w - 0.5) * 0.24 && mid.y > 1.5) {
		c = slab_tone(s, vec3(0.843, 0.757, 0.588), vec3(0.796, 0.702, 0.533), n2, n3, fine);
		if (at.x < 0.24) c *= 1.03;                                       // worn pale where people walk
		return true;
	}
	if (edge < 0.60) {  // earth at the verge, thinning out into the grass
		c = mix(c, vec3(0.776, 0.659, 0.459), n3 > 0.48 ? 0.8 : 0.4);
		return true;
	}
	return false;
}

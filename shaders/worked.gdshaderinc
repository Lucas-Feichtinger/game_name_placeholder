// What people make of the ground: fields, yards, paving, quarry floors and roads. Included by land.gdshader.
// Nothing here follows the edges of the tiles: plots have rounded, frayed borders, and a road is a curve drawn
// through the middles of its tiles. Colours are given as they should look in full sun.

uniform sampler2D tile_map : filter_nearest, repeat_disable;   // built ground, road links, road kind
uniform int built_kind[32];    // how each built ground is drawn (TerrainChunk.WORKED)
uniform vec3 built_a[32];      // its two tones
uniform vec3 built_b[32];
uniform vec3 built_crop[32];   // what stands on it, seen from far away (black: nothing)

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

// Stones of no particular shape set close together: xy the middle of the stone a point lies in, z how far it is from
// the joint around it (in stone widths), w the stone's number 0..1.
vec4 stones_at(vec2 p, float size) {
	vec2 g = p / size;
	vec2 i = floor(g);
	float d1 = 9.0;
	float d2 = 9.0;
	vec2 best = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 m = c + 0.5 + (vec2(h2(c + 301.0), h2(c + 613.0)) - 0.5) * 0.62;
			float d = distance(g, m);
			if (d < d1) { d2 = d1; d1 = d; best = m; }
			else if (d < d2) { d2 = d; }
		}
	}
	return vec4(best * size, d2 - d1, h2(best * 97.0));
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
		vec4 s = stones_at(p, 0.36);
		vec3 c = mix(a, b, floor(s.w * 4.0) / 3.0);
		vec2 o = p - s.xy;
		if (s.z < 0.16 * fine) c = b * 0.66;
		else if (o.x + o.y < -0.14) c *= 1.06;
		else if (o.x + o.y > 0.16) c *= 0.91;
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
		if (min(e.x, e.y) < 0.07 * fine) c = b * 0.72;                     // saw and wedge cuts
		if (n2 > 0.62) c = mix(c, vec3(0.871, 0.812, 0.682), 0.6);        // stone dust
		if (speck > 0.95) c *= speck > 0.975 ? 1.08 : 0.8;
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
		if (speck < 0.02) c *= 0.82;
		else if (speck > 0.975) c = vec3(0.816, 0.776, 0.694);
		return true;
	}
	vec4 s = stones_at(p, 0.33);
	vec2 mid = road_at(s.xy);  // a stone is laid whole or not at all, so the kerb is as uneven as the stones
	if (mid.x < 0.50 + (s.w - 0.5) * 0.14 && mid.y > 1.5) {
		vec2 o = p - s.xy;
		float t = fract(s.w * 7.0);
		vec3 stone = t < 0.22 ? vec3(0.745, 0.690, 0.584) : t < 0.5 ? vec3(0.812, 0.761, 0.647) : t < 0.8 ? vec3(0.863, 0.816, 0.706) : vec3(0.902, 0.863, 0.765);
		if (mid.x > 0.40) stone *= 0.92;                                  // the kerb: greyer, rougher
		if (s.z < 0.17 * fine) c = s.w > 0.72 ? vec3(0.573, 0.573, 0.345) : vec3(0.545, 0.478, 0.365);  // joints: earth, some grass
		else c = stone * (o.x + o.y < -0.13 ? 1.06 : o.x + o.y > 0.15 ? 0.90 : 1.0);
		return true;
	}
	if (edge < 0.66) {  // earth at the verge
		c = n3 > 0.5 ? vec3(0.698, 0.584, 0.392) : mix(c, vec3(0.620, 0.514, 0.341), 0.7);
		return true;
	}
	return false;
}

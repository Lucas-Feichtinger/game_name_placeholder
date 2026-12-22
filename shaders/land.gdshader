shader_type spatial;
render_mode specular_disabled;
// The ground of the islands, painted like a pixel-art landscape rather than laid out in tiles.
// One grid mesh per map chunk is bent to the height map; every pixel then works out what it shows:
// - meadow in flat dabs of colour with ragged, grassy borders, from lush by the water to parched gold and bare earth;
// - sand along the shore, needle litter under the woods, trodden earth and gravel round the rocks;
// - limestone on everything steep: angular blocks, each facet with its own tone, with cracks between them;
// - yards, fields and paving where something is built, with soft uneven edges, and roads curving from tile to tile.
// Colours are given as they should look in full sun.

const float TILE = 1.6;
const float CELL = 0.4;
const float FIRST = -0.6;   // plane position of the first height

uniform sampler2D height_map : filter_nearest, repeat_disable;
uniform sampler2D bank_map : filter_linear, repeat_disable;    // distance to a river's edge
uniform sampler2D shore_map : filter_linear, repeat_disable;   // distance from the sea
uniform sampler2D cover_map : filter_linear, repeat_disable;   // forest, near rock, lushness
uniform vec3 sun_gain = vec3(1.55, 1.25, 0.92);                // what full sun and sky do to a colour

varying vec3 wp;       // place in the world
varying vec3 wn;       // the land's slope there
varying float grain;   // a little noise for the light's steps (fragment -> light)

#include "res://shaders/stone.gdshaderinc"
#include "res://shaders/worked.gdshaderinc"

float height(vec2 at) {
	ivec2 s = ivec2(round((at - FIRST) / CELL));
	return texelFetch(height_map, clamp(s, ivec2(0), textureSize(height_map, 0) - 1), 0).r;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float y = height(w.xz);
	VERTEX.y += IN_SHADOW_PASS ? y - 0.09 : y;  // sunk a little in the sun's own picture, so open ground never shades itself
	wp = vec3(w.x, y + w.y, w.z);
	float e = CELL;
	wn = normalize(vec3(height(w.xz - vec2(e, 0)) - height(w.xz + vec2(e, 0)), 2.0 * e, height(w.xz - vec2(0, e)) - height(w.xz + vec2(0, e))));
	NORMAL = wn;
}

// The dabs of the meadow, from lush (0) over straw and gold to bare earth (1).
const vec3 DABS[8] = vec3[8](
	vec3(0.502, 0.616, 0.282),   // 809d48
	vec3(0.592, 0.659, 0.318),   // 97a851
	vec3(0.678, 0.682, 0.353),   // adae5a
	vec3(0.753, 0.714, 0.380),   // c0b661
	vec3(0.808, 0.737, 0.408),   // cebc68
	vec3(0.773, 0.667, 0.376),   // c5aa60
	vec3(0.714, 0.580, 0.337),   // b69456
	vec3(0.647, 0.502, 0.325));  // a58053

vec3 meadow(float dry) {
	return DABS[int(clamp(dry, 0.0, 0.999) * 8.0)];
}

void fragment() {
	// a pixel grid on the ground that matches the picture's own pixels: 16 to a unit across, 10.3 away from the
	// camera, which looks down at 40 degrees; it turns with the camera's quarter turns
	vec3 right3 = INV_VIEW_MATRIX[0].xyz;
	vec2 right = abs(right3.x) > abs(right3.z) ? vec2(sign(right3.x), 0.0) : vec2(0.0, sign(right3.z));
	vec2 away = vec2(right.y, -right.x);
	vec2 s = vec2(dot(wp.xz, right), dot(wp.xz, away));
	float unit = fwidth(wp.x) + fwidth(wp.z);              // world units per picture pixel
	float coarse = max(1.0, floor(unit * 12.0));            // zoomed out, the dabs' grain grows with the pixels
	vec2 px = vec2(16.0, 10.3) / coarse;
	vec2 cell = floor(s * px);
	vec2 q = (cell + 0.5) / px;
	vec2 p = q.x * right + q.y * away;                     // the pixel's place, snapped
	// blades: each column of pixels is pulled up a little, so borders look like grass and not like a map
	float blade = h2(vec2(cell.x, floor(cell.y / 4.0)));
	vec2 g = p - away * (blade * 0.42 - 0.1);

	vec4 cover = texture(cover_map, p / TILE / vec2(textureSize(cover_map, 0)) + 0.5 / vec2(textureSize(cover_map, 0)));
	vec2 fine = (p - FIRST) / CELL + 0.5;
	float bank = texture(bank_map, fine / vec2(textureSize(bank_map, 0))).r;
	float shore = texture(shore_map, (p + 0.8) / 0.8 / vec2(textureSize(shore_map, 0))).r;

	// noise stretched across the picture, so the dabs lie flat like brush strokes
	vec2 w = vec2(dot(g, right), dot(g, away));
	float n1 = vn(w / vec2(15.0, 11.0)) * 0.62 + vn(w / vec2(6.5, 4.4) + 31.0) * 0.38;
	float n2 = vn(w / vec2(3.1, 1.9) + 9.0);
	float n3 = vn(w / vec2(0.85, 0.42) + 57.0);
	grain = (n3 - 0.5) * 0.08;

	float steep = 1.0 - wn.y;
	float rocky = cover.g;

	// --- meadow
	float dry = 0.80 - cover.b * 0.62 + (n1 - 0.5) * 0.80 + (n2 - 0.5) * 0.17 + (n3 - 0.5) * 0.085;
	dry += rocky * 0.36 + smoothstep(0.08, 0.26, steep) * 0.2;
	vec3 c = meadow(dry);
	float tall = smoothstep(0.56, 0.72, vn(w / vec2(5.0, 3.2) + 71.0));   // where the grass stands in tufts
	float mark = h2(vec2(cell.x, floor((cell.y + floor(h2(vec2(cell.x, 5.0)) * 3.0)) / 3.0)) + 900.0);
	if (mark < 0.008 + tall * 0.10) c = meadow(dry + 0.13) * 0.94;
	else if (mark > 0.994 - tall * 0.09) c = meadow(clamp(dry - 0.11, 0.0, 0.6)) * 1.05;

	// --- under the trees
	float wood = cover.r > 0.5 ? smoothstep(0.42, 0.62, cover.a + (n2 - 0.5) * 0.22 + (n3 - 0.5) * 0.12) : 0.0;
	wood = min(wood, smoothstep(0.3, 0.6, cover.r + (n3 - 0.5) * 0.3));
	if (wood > 0.5) {
		c = n2 > 0.52 ? vec3(0.494, 0.478, 0.262) : vec3(0.435, 0.443, 0.243);
		if (mark > 0.9) c = vec3(0.604, 0.522, 0.306);  // needles and dry leaves
	} else if (wood > 0.12 && n3 > 0.42) {
		c *= 0.86;
	}

	// --- sand
	float beach = 0.40 + (n2 - 0.5) * 0.24 + (n3 - 0.5) * 0.12 - wp.y;
	if (beach > 0.0 && shore < 11.0 && steep < 0.2) {
		c = vec3(0.898, 0.812, 0.608);
		if (n1 + (n2 - 0.5) * 0.5 > 0.62) c = vec3(0.855, 0.757, 0.537);
		if (beach < 0.05 && n3 > 0.4) c = vec3(0.792, 0.706, 0.451);
		if (wp.y < 0.075 + (n2 - 0.5) * 0.06) c = vec3(0.761, 0.651, 0.443);  // wet
		float peb = h2(cell + 400.0);
		if (peb < 0.012 + 0.05 * smoothstep(0.62, 0.8, n2)) c *= peb < 0.02 ? 0.74 : 1.06;
	}

	// --- along a river: gravel at the water's edge, dark damp earth
	if (bank < 0.75 + (n2 - 0.5) * 0.8) {
		c = n3 > 0.5 ? vec3(0.671, 0.620, 0.486) : vec3(0.580, 0.525, 0.404);
		if (h2(cell + 77.0) > 0.86) c = vec3(0.776, 0.741, 0.639);
		if (bank < 0.12) c = vec3(0.404, 0.404, 0.337);
	}

	vec3 n = wn;
	float solid = 0.0;
	// --- rock
	float bare = steep * 2.1 + (rocky - 0.5) * 0.35 + (n2 - 0.5) * 0.22 + (n3 - 0.5) * 0.12;
	if (bare > 0.62) {
		solid = 1.0;
		// the facets: blocks of the cliff face turned a little this way and that, all in the land's own stone
		vec3 r = vec3(p.x, floor(wp.y * 14.0) / 14.0, p.y);
		vec3 b = floor(vec3(dot(r, normalize(vec3(0.82, 0.1, 0.5))) * 0.62, r.y * 0.55, dot(r, normalize(vec3(-0.46, 0.06, 0.88))) * 0.55) + vn3(r * 0.5) * 0.9);
		vec3 rnd = vec3(h3(b), h3(b + 31.0), h3(b + 67.0));
		n = normalize(wn + (rnd - 0.5) * vec3(0.95, 0.5, 0.95));
		c = limestone(r, n, rnd.y, 1.3);
		if (quarry_at(p) + (n2 - 0.5) * 0.5 > 0.5) {
			c = cut_face(r, wn);
			n = wn;
		}
		if (wn.y > 0.70 && n2 > 0.5) { c = meadow(clamp(dry, 0.45, 0.8)); solid = 0.0; n = wn; }  // grass on the ledges
	} else if (bare > 0.47) {  // scree and trodden earth at the foot
		c = n3 > 0.55 ? vec3(0.690, 0.553, 0.333) : vec3(0.596, 0.463, 0.294);
		if (h2(cell + 12.0) > 0.9) c = vec3(0.757, 0.725, 0.675);
	}

	// --- what people made of it
	float joints = coarse < 1.5 ? 1.0 : 0.0;
	vec2 plot = plot_at(p + (vec2(vn(p * 1.05 + 13.0), vn(p * 1.05 + 57.0)) - 0.5) * 0.5 + (n3 - 0.5) * 0.16);
	if (plot.y > 0.5 && (solid < 0.5 || plot.y > 0.8)) {
		int id = int(plot.x);
		if (built_kind[id] == 0) {  // pasture: the meadow, grazed short
			c = meadow(clamp(dry * 0.7 + built_a[id].r, 0.0, 0.8));
		} else {
			c = built(id, plot.y, p, cell, n2, n3, joints);
			if (crop_paint > 0.0 && built_crop[id].r > 0.0 && plot.y > 0.56) {  // as speckled as the ears are from there, in the same rows
				float ear = h2(floor(s * vec2(16.0, 10.3) / max(1.0, coarse * 0.55)) + 41.0) + (fract(p.x / 0.53) < 0.5 ? 0.09 : -0.09);
				c = mix(c, built_crop[id] * (ear > 0.62 ? vec3(1.24, 1.30, 1.06) : ear < 0.32 ? vec3(0.72) : vec3(1.0)), crop_paint);
			}
		}
		solid = 0.0;
		n = wn;
	} else if (plot.y > 0.36 && n3 > 0.60 && solid < 0.5 && built_kind[int(plot.x)] == 1) {
		c = mix(c, built_a[int(plot.x)], 0.6);  // grass trodden thin round a yard
	}
	if (road(p, cell, n2, n3, joints, c)) {
		solid = 0.0;
		n = wn;
	}

	ALBEDO = lin(c) / sun_gain;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = solid > 0.5 ? 0.5 : 1.0;  // grass gets no hard highlights from the outline pass
}

void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) / 0.588 * ATTENUATION + grain;
	float band = l > 1.22 ? 1.10 : l > 0.86 ? 1.0 : l > 0.68 ? 0.82 : l > 0.46 ? 0.62 : l > 0.20 ? 0.40 : l > 0.08 ? 0.2 : 0.0;
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}

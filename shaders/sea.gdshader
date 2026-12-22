shader_type spatial;
render_mode unshaded, cull_disabled;
// Pixel-art sea, drawn on a grid of 8 pixels per world unit:
// - colour by depth, from sunlit water over sand to navy, with ordered dithering where bands meet;
// - in the shallows: the sandy bed showing through, with rippled sand and moving caustic light;
// - at the shore: a foam line hugging the land, wet sheen, and waves rolling in and breaking;
// - out at sea: short wave crests that rise, drift and fade, and the odd glint of sun.
// The shore map (Land.shore_map) holds the distance from the shoreline, + inland and - out to sea, two values to a tile;
// the bank map (Land.bank_map) the distance to the rivers, so the sea runs into their mouths.

uniform sampler2D shore_map : filter_linear, repeat_disable;
uniform sampler2D bank_map : filter_linear, repeat_disable;
uniform float pixel_grow = 1.0;  // how much bigger than the starting pixels; Grow raises this when zooming in
uniform vec3 foam : source_color = vec3(0.95, 0.97, 0.93);
uniform vec3 sand : source_color = vec3(0.62, 0.86, 0.78);     // water over pale sand
uniform vec3 bright : source_color = vec3(0.40, 0.80, 0.78);
uniform vec3 shallow : source_color = vec3(0.24, 0.68, 0.74);
uniform vec3 teal : source_color = vec3(0.16, 0.55, 0.68);
uniform vec3 mid : source_color = vec3(0.12, 0.44, 0.63);
uniform vec3 deep : source_color = vec3(0.10, 0.35, 0.56);
uniform vec3 deeper : source_color = vec3(0.08, 0.27, 0.48);

varying vec3 wp;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

// For the corners noise() mixes between: whole numbers only, exact on every graphics card. With hash() some cards rounded
// one corner differently in neighbouring squares, and the shallows were cut off along straight lines.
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

float bayer4(vec2 p) {
	ivec2 q = ivec2(mod(p, 4.0));
	int i = q.x + q.y * 4;
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return (float(m[i]) + 0.5) / 16.0;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	float pxw = fwidth(wp.x) + fwidth(wp.z);  // world units per picture pixel: far out the fine lines would turn to noise
	float fine_keep = 1.0 - smoothstep(1.15, 2.2, pixel_grow);  // zoomed in, Grow makes each dither cell a block
	vec2 px = floor(wp.xz * 8.0);          // the water's own pixel grid
	vec2 q = (px + 0.5) / 8.0;             // world position snapped to it
	vec2 size_ = vec2(textureSize(shore_map, 0));
	vec2 on_map = clamp(q, vec2(0.0), (size_ - 2.0) * 0.8);
	float out_ = -texture(shore_map, (on_map + 0.8) / 0.8 / size_).r + distance(q, on_map);  // how far out to sea, past the map's edge too
	float mouth = -texture(bank_map, ((q + 0.6) / 0.4 + 0.5) / vec2(textureSize(bank_map, 0))).r;
	if (out_ < 1.5) out_ = max(out_, min(mouth, 1.5));
	float d = clamp(out_ / 10.0, 0.0, 1.0);
	float shelf = 1.0 - smoothstep(5.0, 11.0, out_ + (noise(q * 0.06) - 0.5) * 9.0);  // shallows, reaching out unevenly
	float wobble = noise(q * 0.35 + vec2(t * 0.05, 0.0)) - 0.5;  // irregular shore lines

	// depth: shallow shelves stay light far out, open water darkens more quickly
	float far = clamp(out_ / 13.5, 0.0, 1.0);
	float depth = mix(smoothstep(0.0, 0.85, far), min(far * 1.3, 0.42), shelf);
	depth += wobble * 0.08 + (bayer4(px) - 0.5) * 0.07 * (1.0 - smoothstep(0.22, 0.42, pxw)) * fine_keep;  // far out, or close with grown pixels, the dither would only make specks
	depth += (noise(q * 0.05 + vec2(t * 0.01, 0.0)) - 0.5) * 0.22 * smoothstep(0.45, 0.8, depth);  // slow patches out at sea
	vec3 c = deeper;
	if (depth < 0.86) c = deep;
	if (depth < 0.66) c = mid;
	if (depth < 0.48) c = teal;
	if (depth < 0.3) c = shallow;
	if (depth < 0.16) c = bright;
	if (depth < 0.07) c = sand;

	// the bed in the shallows: rippled sand and caustic light moving over it
	if (depth < 0.48) {
		float ripple = sin(q.x * 3.1 + q.y * 1.4 + noise(q * 0.8) * 4.0);
		if (ripple > 0.82) c *= 1.06;
		float n1 = noise(q * 1.7 + vec2(t * 0.35, t * 0.2));
		float n2 = noise(q * 1.7 * 1.31 + vec2(-t * 0.25, t * 0.31) + 7.0);
		if (abs(n1 - n2) < 0.035 * (1.0 - depth)) c = mix(c, foam, 0.35 * (1.0 - smoothstep(0.12, 0.26, pxw)) * fine_keep);
	}

	// the surface: low wave crests lying across the picture, each rising, drifting a little and fading again
	if (depth > 0.14 && pxw < 0.42) {
		float fine = min(8.0, 1.7 / pxw);  // how many rows of pixels to a unit
		vec3 right3 = INV_VIEW_MATRIX[0].xyz;
		vec2 right = abs(right3.x) > abs(right3.z) ? vec2(sign(right3.x), 0.0) : vec2(0.0, sign(right3.z));
		vec2 s = vec2(dot(q, right), dot(q, vec2(right.y, -right.x)) + t * 0.10);
		for (int k = 0; k < 2; k++) {  // a layer of longer crests and one of short ones between them
			vec2 size = k == 0 ? vec2(4.6, 1.75) : vec2(2.5, 1.15);
			vec2 g = s / size + float(k) * 0.37;
			g.x += hash(vec2(floor(g.y), 3.0 + float(k)));
			vec2 cell = floor(g);
			float pick = hash(cell + 11.0 * float(k + 1));
			float life = fract(t * 0.085 + hash(cell + 5.0)) * 1.7;
			if (pick < 0.62 && life < 1.0) {
				vec2 o = (fract(g) - vec2(0.5, 0.35 + 0.3 * hash(cell + 23.0))) * size;
				float half_ = size.x * (0.16 + 0.22 * hash(cell + 41.0)) * sin(life * 3.14159);
				float bow = 0.16 * cos(o.x / size.x * 6.0 + pick * 9.0) - 0.05 * sin(o.x * 2.3);
				float y = floor((o.y - bow) * fine);
				if (abs(o.x) < half_) {
					if (y == 0.0) c = mix(c, foam, depth > 0.5 ? 0.24 : 0.36);
					else if (y == -1.0 && abs(o.x) < half_ * 0.75) c *= 0.93;  // its shaded side
				}
			}
		}
	}
	// sun glints
	if (depth > 0.15 && pxw < 0.3 && fine_keep > 0.45 && hash(px + floor(t * 2.5) * 17.0) > 0.9985) c = foam;

	// shore: wet sheen, waves rolling in and breaking, and the foam line against the land
	float edge = 0.03 + wobble * 0.025;
	if (d < 0.14) {
		float phase = fract(d * 7.0 + t * 0.16 + wobble * 0.6);  // lines moving toward the land
		float fade = 1.0 - d / 0.14;
		if (phase > 0.9 && hash(px * 0.5 + floor(t * 3.0)) < fade + 0.2) c = mix(c, foam, 0.75 * fade + 0.15);
	}
	if (d < edge + 0.035) c = mix(c, foam, 0.45);
	float surge = 0.012 * sin(t * 1.3 + q.x * 0.4 + q.y * 0.3);
	if (d < edge + surge) c = foam;
	ALBEDO = c;
}

shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled;
// The one material for buildings, terrain and plants (see PixelArt).
// - Solid faces: vertex colour x a pixel texture (id in the colour alpha), laid out in world units.
// - Cards (UV2 = size > 0): camera-facing sprites for leaves, grass and flowers; shaded through the
//   normal given to them (the clump's direction from the plant's centre), cut out by the sprite's alpha.
// - Light comes in three hard steps, like hand-shaded pixel art; shadows are cool, set by the ambient light.

uniform sampler2DArray surfaces : filter_nearest_mipmap, repeat_enable;
uniform sampler2DArray cards : filter_nearest, repeat_disable;
uniform float texel_scale = 0.25;  // world units -> texture repeats (16 texels per unit / 64 per tile)

uniform float shaded = 0.0;        // 1: cards stand in the shade of other things (for low plants, which cast none)
uniform int every = 1;             // low plants: only every so many are drawn (a setting)

uniform float sway = 0.0;          // how far crowns move in the wind, per unit of height
uniform float px_world = 0.05;     // world units per picture pixel, set by the camera
uniform float bend = 0.0;          // how far a gust of wind bows grass and crops, per unit of height

varying float local_y;
varying flat float card;
varying flat float gust;           // 0 to 1: how much a gust lies on this plant now

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

// Which plants go is drawn from where each stands, not from its number in the list: that changes with every plant that
// comes or goes, and half the meadow round a new house would jump. Whole numbers only, the same on every graphics card.
bool thinned(vec2 at) {
	uvec2 p = uvec2(ivec2(floor(at * 16.0)) + 70000);
	uint n = p.x * 374761393u + p.y * 668265263u;
	n = (n ^ (n >> 13u)) * 1274126177u;
	return (n ^ (n >> 16u)) % uint(every) != 0u;
}

void vertex() {
	local_y = VERTEX.y;
	card = UV2.x > 0.0 ? 1.0 : 0.0;
	gust = 0.0;
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (card > 0.5) {
		vec2 size = UV2 * length(MODEL_MATRIX[0].xyz);
		v.xy += vec2((UV.x - 0.5) * size.x, (0.5 - UV.y) * size.y);
		if (sway > 0.0 && !IN_SHADOW_PASS) {  // whole picture pixels, bough after bough
			vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
			float wind = sin(TIME * 0.6 + at.x * 0.3 + at.z * 0.2) * 0.6 + sin(TIME * 1.1 + at.x * 1.1 + at.y * 1.3 + at.z * 0.9) * 0.4;
			v.x += round(wind * sway * VERTEX.y * length(MODEL_MATRIX[1].xyz) / px_world) * px_world;
		}
		if (bend > 0.0) {  // gusts run over the meadows in long uneven fronts, down the wind; the foot stays where it is
			vec2 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
			float front = sin(dot(at, vec2(0.21, 0.09)) - TIME * 1.15 + sin(at.y * 0.13 + TIME * 0.1) * 1.4);
			gust = smoothstep(0.35, 1.0, front) * (0.55 + 0.45 * sin(at.x * 0.05 - at.y * 0.07 + TIME * 0.23));
			float flutter = sin(TIME * 5.0 + at.x * 3.0 + at.y * 2.0) * 0.35 * gust;
			v.x += round((gust + flutter) * bend * size.y * (1.0 - UV.y) / px_world) * px_world;
		}
		v.z += size.y * 0.5;  // lean toward the camera so the card doesn't sink into the ground
	}
	if (every > 1 && thinned(MODEL_MATRIX[3].xz)) v = vec3(0.0);  // all corners in one spot: nothing to draw
	VERTEX = v;
	NORMAL = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float id = round((1.0 - COLOR.a) * 20.0);
	vec3 base = to_linear(COLOR.rgb);
	if (card > 0.5) {
		vec4 t = texture(cards, vec3(UV, id));
		if (t.a < 0.5) {
			discard;
		}
		base *= t.rgb * (1.25 + 0.16 * gust);  // blades laid over show the light
		ROUGHNESS = 1.0;  // tells the outline pass: no edge highlights inside foliage
	} else {
		if (id > 0.5) {
			base *= texture(surfaces, vec3(UV * texel_scale, id)).rgb * 1.25;
		}
		if (id == 1.0 || id == 2.0) {
			base *= mix(0.82, 1.0, smoothstep(0.0, 0.3, local_y));  // grime at the foot of walls
		}
		ROUGHNESS = 0.5;
	}
	ALBEDO = base;
}

void light() {
	// a sprite would shadow itself (in the shadow pass it turns to face the sun), so cards skip received shadows
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * (card > 0.5 && shaded < 0.5 ? 1.0 : ATTENUATION);
	float band = l > 0.45 ? 1.0 : (l > 0.16 ? 0.66 : (l > 0.03 ? 0.34 : 0.0));
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}

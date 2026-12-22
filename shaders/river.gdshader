shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Rivers: a ribbon of clear water along each river's line (see RiverView), over a pebbly bed.
// - streaks of light drift downstream, quicker in midstream; the water deepens from pale edges to teal;
// - a broken line of foam hugs the banks and stones; where the bed drops the water turns to white streaks,
//   with foam boiling at the foot; at the mouth it takes on the colours of the bay.
// UV: across (-1..1 from edge to edge), along (world units). COLOR: r how steeply it falls, g foam, b nearness to the sea.

#include "res://shaders/stone.gdshaderinc"

uniform sampler2D bank_map : filter_linear, repeat_disable;
uniform vec3 sun_gain = vec3(1.55, 1.25, 0.92);

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME;
	vec2 p = (floor(wp.xz * vec2(16.0, 11.0)) + 0.5) / vec2(16.0, 11.0);
	float edge = texture(bank_map, ((p + 0.6) / 0.4 + 0.5) / vec2(textureSize(bank_map, 0))).r;  // to the bank, negative in the water
	float across = floor(UV.x * 9.0) / 9.0;
	vec3 c;
	float bed = vn(p * 3.2) * 0.6 + vn(p * 8.0) * 0.4;
	float deep = 1.0 - smoothstep(-0.75, -0.12, edge + (vn(p * 1.7) - 0.5) * 0.3);
	c = deep > 0.66 ? vec3(0.212, 0.494, 0.533) : deep > 0.28 ? vec3(0.286, 0.584, 0.596) : vec3(0.412, 0.678, 0.651);
	if (deep < 0.5 && bed > 0.62) c = mix(c, vec3(0.725, 0.694, 0.557), 0.38);      // pebbles showing through
	c = mix(c, vec3(0.353, 0.737, 0.737), COLOR.b * 0.75);
	float lane = floor(UV.x * 7.0 + vn(vec2(UV.y * 0.35, 3.0)) * 2.0);
	float speed = mix(1.1, 0.55, min(abs(lane - 0.5) / 7.0, 1.0));  // one for the whole lane: multiplied by the time, a speed for every pixel tore the streaks to noise
	float streak = h2(vec2(lane, floor(UV.y * 1.25 - t * speed * 1.25 + h2(vec2(lane, 8.0)) * 9.0)));
	if (streak > 0.86 && abs(UV.x) < 0.9) c = mix(c, vec3(0.690, 0.875, 0.839), 0.65);
	if (h2(floor(wp.xz * 9.0) + floor(t * 3.0) * 13.0) > 0.988) c = vec3(0.945, 0.973, 0.937);
	float lap = 0.03 * sin(t * 1.7 + UV.y * 2.1);  // the water stands a little way up the bank
	if (edge > 0.17 + lap && vn(p * 3.1 + vec2(t * 0.2, 0.0)) > 0.4) c = vec3(0.804, 0.906, 0.867);
	else if (edge > 0.07 + lap && vn(p * 4.3 + vec2(t * 0.16, 7.0)) > 0.66) c = vec3(0.612, 0.816, 0.780);
	// falls and rapids
	float fall = COLOR.r;
	if (fall > 0.28) {
		float col = floor(UV.x * 10.0 + 40.0);
		float drop = h2(vec2(col, floor(UV.y * 2.6 - t * 5.2 + h2(vec2(col, 1.0)) * 5.0)));
		c = drop > 0.60 ? vec3(0.957, 0.980, 0.961) : drop > 0.26 ? vec3(0.780, 0.914, 0.898) : vec3(0.478, 0.745, 0.757);
	} else if (COLOR.g > 0.05 && h2(floor(wp.xz * 6.0 + vec2(0.0, 0.5)) + floor(t * 5.0) * 7.0) < COLOR.g * 1.1) {
		c = vec3(0.945, 0.973, 0.949);
	}
	ALBEDO = lin(c) / sun_gain;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += mix(0.42, 1.0, step(0.5, ATTENUATION)) * LIGHT_COLOR / PI;
}

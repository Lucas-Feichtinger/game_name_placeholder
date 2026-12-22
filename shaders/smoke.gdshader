shader_type spatial;
render_mode skip_vertex_transform, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Smoke and steam (scripts/smoke.gd): puffs that rise, grow, drift down the wind and thin out. Each is a card facing the
// camera, cut out pixel for pixel on the picture's own grid. UV: the corner (-1..1). UV2.x: which puff, 0 to 1.

uniform float px_world = 0.05;             // world units per picture pixel, set by the camera
instance uniform float lit = 1.0;          // 0: the fire is out
instance uniform float seed = 0.0;
instance uniform vec3 tone : source_color = vec3(0.80, 0.78, 0.76);
instance uniform float tall = 1.0;         // how high it goes before it is gone

varying vec2 at;                           // place on the puff, in world units
varying flat float size;
varying flat float life;
varying flat float which;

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

void vertex() {
	float turn = TIME * 0.13 + UV2.x + seed;
	life = fract(turn);
	which = floor(turn) * 3.0 + UV2.x * 17.0 + seed * 40.0;
	vec3 w = MODEL_MATRIX[3].xyz;
	float drift = pow(life, 1.6) * (1.0 + 0.35 * sin(TIME * 0.21 + w.x * 0.05));  // the same wind that bends the grass
	w += vec3(0.92, 0.0, 0.39) * drift * 1.3 * tall;
	w.x += sin(life * 7.0 + which) * 0.07 * life;
	w.y += (1.0 - pow(1.0 - life, 1.5)) * 1.9 * tall;
	size = mix(0.09, 0.40, sqrt(life)) * mix(0.8, 1.0, tall);
	vec3 v = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	v.xy = round(v.xy / px_world) * px_world;
	at = UV * (size + px_world);
	v.xy += at;
	VERTEX = lit > 0.01 ? v : vec3(0.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 q = (floor(at / px_world) + 0.5) * px_world;
	float edge = length(q * vec2(1.0, 1.12)) / size + (noise(q * 9.0 + which * 5.3) - 0.5) * 0.55;
	if (edge > 0.86) discard;
	float thin = (1.0 - smoothstep(0.35, 1.0, life)) * smoothstep(0.0, 0.08, life) * lit;
	thin = ceil(thin * 5.0 - 0.3) / 5.0;       // in clean steps, like all the light here
	if (thin <= 0.0) discard;
	float sunny = (q.y - q.x * 0.7) / size + (noise(q * 7.0 + which * 2.1) - 0.5) * 0.5;  // the sun stands to the left
	ALBEDO = tone * (sunny > 0.25 ? 1.10 : sunny > -0.35 ? 0.94 : 0.76);
	ALPHA = thin * (edge > 0.62 ? 0.38 : 0.66);
}

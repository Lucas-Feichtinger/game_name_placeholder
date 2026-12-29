shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, specular_disabled;
// What flies about in a battle (scripts/battle_fx.gd). An instance's transform isn't one: its twelve numbers say where
// it began, how it flies and when; from them and the clock every corner finds its place.
//   bits:   place; speed; (began, life, weight); (ground, size, growth)
//   stains: place; (size, seconds to spread, turn); (began, life, -)
//   arrows, stones: from; to; (began, seconds, how high the arc); (seconds it stays, size, turn)

uniform int what = 0;
uniform float clock = 0.0;

varying flat vec3 own;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	vec3 place = MODEL_MATRIX[3].xyz;
	vec3 a = MODEL_MATRIX[0].xyz;
	vec3 b = MODEL_MATRIX[1].xyz;
	vec3 c = MODEL_MATRIX[2].xyz;
	float t = clock - b.x;
	vec3 at = vec3(0.0);
	vec3 n = NORMAL;
	bool there = t >= 0.0;
	if (what == 0) {
		there = there && t < b.y;
		vec3 p = place + a * t - vec3(0.0, 0.5 * b.z * t * t, 0.0);
		if (p.y < c.x) {  // it has come down: it lies where it fell
			float v = a.y + sqrt(max(a.y * a.y + 2.0 * b.z * (place.y - c.x), 0.0));
			float land = b.z > 0.0 ? v / b.z : t;
			p = vec3(place.x + a.x * land, c.x, place.z + a.z * land);
		}
		float left = 1.0 - t / max(b.y, 0.001);
		at = p + VERTEX * (c.y + c.z * t) * min(1.0, left * 3.0);
	} else if (what == 1) {
		there = clock >= b.x && clock < b.x + b.y;
		float s = a.x * mix(0.25, 1.0, smoothstep(0.0, 1.0, t / max(a.y, 0.01))) * min(1.0, (b.y - t) / 6.0);
		mat2 r = mat2(vec2(cos(a.z), sin(a.z)), vec2(-sin(a.z), cos(a.z)));
		at = place + vec3(0.0, VERTEX.y, 0.0);
		at.xz += r * VERTEX.xz * s;
	} else {
		there = there && t < b.y + c.x;
		float k = min(t / max(b.y, 0.001), 1.0);
		vec3 way = a - place + vec3(0.0, 4.0 * b.z * (1.0 - 2.0 * k), 0.0);
		vec3 p = mix(place, a, k) + vec3(0.0, 4.0 * b.z * k * (1.0 - k), 0.0);
		vec3 z = normalize(way);
		vec3 x = normalize(cross(vec3(0.0, 1.0, 0.001), z));
		vec3 y = cross(z, x);
		if (what == 3) {  // a stone tumbles
			float s = c.z + min(t, b.y) * 9.0;
			vec3 y2 = y * cos(s) + z * sin(s);
			z = z * cos(s) - y * sin(s);
			y = y2;
		}
		mat3 m = mat3(x, y, z);
		at = p + m * VERTEX * c.y;
		n = m * n;
	}
	own = COLOR.rgb;
	if (!there) at = vec3(0.0, -500.0, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	if (what == 1) POSITION = PROJECTION_MATRIX * vec4(VERTEX + vec3(0.0, 0.0, 0.3), 1.0);  // over the grass, under the men
	else POSITION = PROJECTION_MATRIX * vec4(VERTEX + vec3(0.0, 0.0, IN_SHADOW_PASS ? 0.0 : 0.6), 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}

void fragment() {
	ALBEDO = to_linear(own);
	ROUGHNESS = 1.0;  // too small for outlines
}

void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float band = l > 0.45 ? 1.0 : (l > 0.16 ? 0.66 : (l > 0.03 ? 0.34 : 0.0));
	DIFFUSE_LIGHT += band * LIGHT_COLOR / PI;
}

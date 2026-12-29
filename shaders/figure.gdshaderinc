// People, soldiers and war machines (scripts/rig.gd). Every corner follows one bone (UV2.x); the bones' places for every
// frame of every movement stand in `poses`, three texels a bone, a row a frame. Light and colours as in world.gdshader.

uniform sampler2DArray surfaces : filter_nearest_mipmap, repeat_enable;
uniform sampler2D poses : filter_nearest, repeat_disable;
uniform float clock = 0.0;       // seconds of game time
uniform float texel_scale = 0.25;

instance uniform vec4 play = vec4(0.0, 1.0, 0.0, 1.0);  // first row, frames (less than 0: once), when it began, seconds
instance uniform vec4 was = vec4(0.0, 1.0, 0.0, 1.0);   // the movement before, faded out ...
instance uniform float since = -9.0;                    // ... from this moment on
instance uniform float gone = -1.0;                     // when it began to sink into the ground, less than 0: it doesn't
instance uniform float lift = 0.0;                     // how far it is drawn in front of where it stands: soldiers, so that grass never hides a fight
instance uniform vec3 cloth = vec3(0.9, 0.87, 0.78);
instance uniform vec3 trim = vec3(0.7, 0.3, 0.2);
instance uniform vec3 skin = vec3(0.85, 0.64, 0.48);
instance uniform vec3 hair = vec3(0.23, 0.16, 0.12);

varying flat vec3 own;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

mat4 row_at(int bone, int row) {
	return mat4(texelFetch(poses, ivec2(bone * 3, row), 0), texelFetch(poses, ivec2(bone * 3 + 1, row), 0), texelFetch(poses, ivec2(bone * 3 + 2, row), 0), vec4(0.0));
}

mat4 pose_at(vec4 p, int bone) {
	float t = (clock - p.z) / max(p.w, 0.001);
	int n = int(abs(p.y));
	int a;
	int b;
	float f;
	if (p.y > 0.0) {
		f = fract(t) * float(n);
		a = min(int(f), n - 1);
		b = (a + 1) % n;
	} else {
		f = clamp(t, 0.0, 1.0) * float(n - 1);
		a = min(int(f), n - 1);
		b = min(a + 1, n - 1);
	}
	f -= float(a);
	mat4 x = row_at(bone, int(p.x) + a);
	mat4 y = row_at(bone, int(p.x) + b);
	return mat4(mix(x[0], y[0], f), mix(x[1], y[1], f), mix(x[2], y[2], f), vec4(0.0));
}

// Where a corner is in the model's own frame, its normal with it.
void bend(inout vec3 at, inout vec3 n, float bone_id) {
	int bone = int(bone_id + 0.5);
	mat4 m = pose_at(play, bone);
	float k = clamp((clock - since) / 0.16, 0.0, 1.0);
	if (k < 1.0) {
		mat4 o = pose_at(was, bone);
		m = mat4(mix(o[0], m[0], k), mix(o[1], m[1], k), mix(o[2], m[2], k), vec4(0.0));
	}
	vec4 v = vec4(at, 1.0);
	at = vec3(dot(m[0], v), dot(m[1], v), dot(m[2], v));
	n = vec3(dot(m[0].xyz, n), dot(m[1].xyz, n), dot(m[2].xyz, n));
	if (gone >= 0.0) at.y -= max(clock - gone, 0.0) * 0.06;
}

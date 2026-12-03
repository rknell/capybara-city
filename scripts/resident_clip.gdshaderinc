// Per-resident visual masks. This texture is never used by physics/navigation.
// Each row stores three world-to-local rows, then local bounds. low.w is
// 1=box, 2=ellipsoid, 3+0.1*bottom_radius=cylinder; high.w is its top radius.
// 4=semicircular door crown, 5=arch ring; high.w is its inner radius.
// 6=axis-aligned world box, which skips the three matrix texture reads.
uniform sampler2D resident_clip_boxes : filter_nearest, repeat_disable;
varying vec3 resident_clip_world;

bool resident_is_clipped(vec3 world) {
	for (int i = 0; i < 32; i++) {
		float row = (float(i) + 0.5) / 32.0;
		vec4 low = texture(resident_clip_boxes, vec2(0.7, row));
		if (low.w < 0.5) { break; }
		vec4 high = texture(resident_clip_boxes, vec2(0.9, row));
		int kind = int(low.w);
		vec3 local = world;
		if (kind != 6) {
			vec4 p = vec4(world, 1.0);
			local = vec3(dot(texture(resident_clip_boxes, vec2(0.1, row)), p),
				dot(texture(resident_clip_boxes, vec2(0.3, row)), p),
				dot(texture(resident_clip_boxes, vec2(0.5, row)), p));
		}
		if (all(greaterThanEqual(local, low.xyz)) && all(lessThanEqual(local, high.xyz))) {
			vec3 q = (local - (low.xyz + high.xyz) * 0.5) / ((high.xyz - low.xyz) * 0.5);
			if (kind == 2 && dot(q,q) > 1.0) { continue; }
			if (kind == 4 || kind == 5) {
				float radius_squared = q.x*q.x + (q.y+1.0)*(q.y+1.0)*0.25;
				if (radius_squared > 1.0 || (kind == 5 && radius_squared < high.w*high.w)) { continue; }
			}
			if (kind == 3) {
				float radius = mix((low.w - 3.0) * 10.0, high.w, (q.y + 1.0) * 0.5);
				if (dot(q.xz,q.xz) > radius * radius) { continue; }
			}
			return true;
		}
	}
	return false;
}

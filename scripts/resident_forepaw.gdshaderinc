instance uniform vec4 forepaw_elbow = vec4(0.0, 0.0, 0.0, 1.0);

vec3 rotate_forepaw(vec4 q, vec3 v) {
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void bend_forepaw(inout vec3 point, inout vec3 normal) {
	if (dot(forepaw_elbow.xyz, forepaw_elbow.xyz) > 0.000001) {
		vec3 elbow = vec3(sign(point.x) * .372, .550, .051);
		vec3 sleeve_scale = vec3(1.0, .8, 1.0);
		float weight = 1.0 - smoothstep(.49, .61, point.y);
		vec4 q = normalize(mix(vec4(0.0, 0.0, 0.0, 1.0), forepaw_elbow, weight));
		point = elbow + rotate_forepaw(q, (point - elbow) * sleeve_scale) / sleeve_scale;
		normal = normalize(rotate_forepaw(q, normal / sleeve_scale) * sleeve_scale);
	}
}

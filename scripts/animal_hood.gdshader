shader_type spatial;

// The front opening curves over the brow and under the chin in doll coordinates.
uniform vec3 fleece : source_color;
uniform vec3 binding : source_color;
varying float opening;

void vertex() {
	float height = (VERTEX.y - 1.25) / 0.27;
	opening = VERTEX.z + 0.045 - mix(0.40, 0.82, step(0.0, height)) * height * height;
	VERTEX += NORMAL * (0.033 + 0.042 * smoothstep(0.0, 0.11, -opening));
}

void fragment() {
	if (opening > 0.0) { discard; }
	ALBEDO = mix(binding, fleece, smoothstep(0.022, 0.032, -opening));
	ROUGHNESS = 0.98;
}

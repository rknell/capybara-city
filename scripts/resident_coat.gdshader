shader_type spatial;

uniform vec3 coat_color : source_color;
uniform vec3 baked_coat : source_color = vec3(0.741, 0.569, 0.431);
uniform bool has_makeup = false;
uniform sampler2D makeup : source_color, filter_linear, repeat_disable;
uniform vec2 makeup_top_left;
uniform float makeup_width = 1.0;
varying vec2 face_position;
varying float forward_normal;

void vertex() {
	face_position = VERTEX.xy;
	forward_normal = NORMAL.z;
}

void fragment() {
	// Use the sculpt's painted shadows and highlights over the selected coat.
	float shade = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	float base = dot(baked_coat, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = clamp(coat_color * (shade / base), vec3(0.0), vec3(1.0));
	if (has_makeup) {
		vec2 uv = (face_position - makeup_top_left) * vec2(1.0, -1.0) / makeup_width;
		vec4 paint = texture(makeup, uv);
		ALBEDO = mix(ALBEDO, paint.rgb * clamp(shade / base, 0.6, 1.25),
			paint.a * smoothstep(0.0, 0.35, forward_normal));
	}
	ROUGHNESS = 0.86;
	SPECULAR = 0.23;
}

shader_type spatial;

uniform vec3 coat_color : source_color;
uniform vec3 baked_coat : source_color = vec3(0.741, 0.569, 0.431);

void fragment() {
	// Use the sculpt's painted shadows and highlights over the selected coat.
	float shade = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	float base = dot(baked_coat, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = clamp(coat_color * (shade / base), vec3(0.0), vec3(1.0));
	ROUGHNESS = 0.86;
	SPECULAR = 0.23;
}

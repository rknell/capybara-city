shader_type spatial;

uniform vec3 sunset_direction = vec3(0.0, 0.0, -1.0);
uniform float sunset_glint = 0.0;
uniform float movie_time = -1.0;

varying vec3 water_position;

void vertex() {
	water_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = movie_time < 0.0 ? TIME : movie_time;
	float drift = sin(water_position.x * 3.7 + water_position.z * 2.4 + t * .63);
	float swell = sin(water_position.z * 12.0 + drift + t * 1.15);
	float glints = smoothstep(.87, .99, swell);
	glints *= smoothstep(.12, .85, sin(water_position.x * 6.4 - water_position.z * 1.1 - t * .68));
	vec3 deep = OUTPUT_IS_SRGB ? vec3(.27, .49, .47) : vec3(.060, .205, .188);
	vec3 pale = OUTPUT_IS_SRGB ? vec3(.56, .70, .62) : vec3(.274, .448, .342);
	ALBEDO = mix(deep, pale, .20 + .13 * drift + .21 * swell + .32 * glints);
	vec3 reflected_ray = reflect(normalize(water_position - CAMERA_POSITION_WORLD), vec3(0.0, 1.0, 0.0));
	float across = distance(normalize(reflected_ray.xz), normalize(sunset_direction.xz));
	float reflection = (1.0 - smoothstep(.035, .11 + .055 * drift, across))
		* (1.0 - smoothstep(.06, .34, abs(reflected_ray.y - sunset_direction.y)))
		* (.07 + .50 * glints + .23 * smoothstep(.61, 1.0, swell));
	vec3 warm = OUTPUT_IS_SRGB ? vec3(1.0, .65, .30) : vec3(1.0, .38, .07);
	EMISSION = warm * reflection * sunset_glint;
	ROUGHNESS = .43;
	SPECULAR = .27;
}

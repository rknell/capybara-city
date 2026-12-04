shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color;
uniform vec4 trim : source_color;
uniform float travel_speed;
uniform float phase;

void vertex() {
	float drop = UV.y;
	float walking = smoothstep(0.0, 3.3, travel_speed);
	float rushing = smoothstep(3.3, 5.4, travel_speed);
	float ripple = sin(phase - drop * 4.0 + UV.x * 1.6);
	float pitch = drop * (0.27 * walking + 1.24 * rushing + ripple * (0.015 + 0.15 * walking));
	mat2 tilt = mat2(vec2(cos(pitch), sin(pitch)), vec2(-sin(pitch), cos(pitch)));
	// Pivot each column at its shoulder seam.
	VERTEX.yz = tilt * (VERTEX.yz - UV2) + UV2;
	NORMAL.yz = tilt * NORMAL.yz;
}

void fragment() {
	float stripe = smoothstep(0.91, 0.92, UV.y) * (1.0 - smoothstep(0.95, 0.96, UV.y));
	ALBEDO = mix(cloth.rgb, trim.rgb, stripe);
	ROUGHNESS = 0.88;
}

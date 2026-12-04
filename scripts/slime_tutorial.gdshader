shader_type spatial;
render_mode unshaded;
uniform sampler2D lessons : source_color, filter_linear;
void fragment() {
	float playhead = mod(TIME / 3.4,8.0);
	float card = floor(playhead);
	float t = fract(playhead);
	vec2 uv = clamp((UV-0.5)*(1.0-0.025*t)+0.5,0.002,0.998);
	vec2 cell = vec2(mod(card,4.0),floor(card/4.0));
	ALBEDO = texture(lessons,(cell+uv)/vec2(4.0,2.0)).rgb;
	if (UV.y > 0.98) ALBEDO = UV.x < playhead/8.0 ? vec3(0.92,0.20,0.29) : vec3(0.12);
}

shader_type spatial;

#include "res://scripts/resident_forepaw.gdshaderinc"

uniform vec3 coat_color : source_color;
uniform int fur_pattern = 0;
uniform vec3 fur_markings : source_color;
uniform vec3 fur_accent : source_color;
uniform vec3 baked_coat : source_color = vec3(0.741, 0.569, 0.431);
uniform sampler2D clay_grain : repeat_enable, filter_linear_mipmap;
uniform bool has_makeup = false;
uniform sampler2D makeup : source_color, filter_linear, repeat_disable;
uniform vec2 makeup_top_left;
uniform float makeup_width = 1.0;
uniform float skin_glow = 0.0;
uniform float face_mask = 0.0;
varying vec3 clay_position;
varying vec3 grain_weights;
varying vec2 face_position;
varying float forward_normal;

float fur_hash(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float fur_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 low = vec4(fur_hash(cell), fur_hash(cell + vec3(1, 0, 0)),
		fur_hash(cell + vec3(0, 1, 0)), fur_hash(cell + vec3(1, 1, 0)));
	vec4 high = vec4(fur_hash(cell + vec3(0, 0, 1)), fur_hash(cell + vec3(1, 0, 1)),
		fur_hash(cell + vec3(0, 1, 1)), fur_hash(cell + vec3(1, 1, 1)));
	vec4 z = mix(low, high, f.z);
	return mix(mix(z.x, z.y, f.x), mix(z.z, z.w, f.x), f.y);
}

float fur_edge(float distance_to_edge) {
	float width = max(fwidth(distance_to_edge) * 0.65, 0.005);
	return smoothstep(-width, width, distance_to_edge);
}

float spot_distance(vec3 p, vec2 tiles) {
	float angle = atan(p.x, p.z) / TAU + 0.5;
	vec2 uv = vec2(angle, p.y) * tiles;
	uv.x += mod(floor(uv.y), 2.0) * 0.5;
	vec3 cell = vec3(mod(floor(uv.x), tiles.x), floor(uv.y), 0.0);
	vec2 jitter = vec2(fur_hash(cell), fur_hash(cell + vec3(0, 0, 5))) - 0.5;
	vec2 spot = (fract(uv) - 0.5 - jitter * 0.24) * vec2(1.0, 1.15);
	return length(spot) + 0.035 * sin(3.0 * atan(spot.x, spot.y)) + jitter.y * 0.14;
}

vec3 patterned_fur(vec3 p) {
	float x = abs(p.x);
	float markings = 0.0;
	float accent = 0.0;
	if (fur_pattern == 1) { // Tiger stripes taper toward the muzzle and belly.
		float wave = sin(29.0 * (p.y + 0.42 * x + 0.24 * p.z) + 1.1 * sin(13.0 * p.z + 3.0 * p.y));
		markings = fur_edge(wave - mix(0.28, 1.08, smoothstep(0.04, 0.51, p.z)));
	} else if (fur_pattern == 2) {
		float spot = spot_distance(p, vec2(16, 9));
		markings = fur_edge(0.34 - spot);
		accent = fur_edge(0.21 - spot);
	} else if (fur_pattern == 3) {
		markings = fur_edge(0.30 - spot_distance(p, vec2(12, 6)));
	} else if (fur_pattern == 4) {
		vec3 warped = p * 7.8 + (fur_noise(p * 7.0) - 0.5) * vec3(0.63, 0.82, 0.71);
		vec3 tile = abs(fract(warped) - 0.5);
		markings = fur_edge(0.41 - max(max(tile.x, tile.y), tile.z) - 0.22 * min(tile.x + tile.y, tile.z));
	} else if (fur_pattern == 5) {
		float wave = sin(49.0 * (p.y - 0.26 * p.z + 0.17 * x) + 1.65 * sin(10.0 * p.z - 4.0 * p.y));
		markings = fur_edge(wave - 0.14);
	} else if (fur_pattern == 6) {
		float patches = fur_noise(p * 5.4) + 0.17 * (fur_noise(p * 13.0) - 0.5);
		markings = fur_edge(patches - 0.57);
		accent = fur_edge(0.42 - patches);
	} else if (fur_pattern == 7) {
		float bib = length((p - vec3(0, 0.72, 0.33)) / vec3(0.26, 0.36, 0.36));
		markings = fur_edge(1.0 - bib + 0.05 * sin(20.0 * p.y));
	} else if (fur_pattern == 8) {
		markings = fur_edge(0.195 - p.y + 0.027 * sin(18.0 * x + 8.0 * p.z));
		markings = max(markings, fur_edge(min(x - 0.36, 0.50 - p.y + 0.04 * p.z)));
	} else if (fur_pattern == 9) {
		float crest = 0.40 * smoothstep(1.36, 1.55, p.y);
		markings = fur_edge(min(0.14 - x + 0.022 * sin(14.0 * p.y), 0.14 + crest - p.z + 0.08 * cos(5.0 * p.y)));
	} else if (fur_pattern == 10) {
		float mask = length((vec3(x, p.yz) - vec3(0.31, 1.33, 0.30)) / vec3(0.30, 0.16, 0.37));
		float muzzle = length((p - vec3(0, 1.15, 0.57)) / vec3(0.28, 0.18, 0.31));
		markings = fur_edge(1.0 - mask);
		accent = fur_edge(1.0 - muzzle);
	} else if (fur_pattern == 11) {
		markings = fur_edge(0.22 - spot_distance(p, vec2(38, 26)));
	} else if (fur_pattern == 12) {
		float veins = sin(18.0 * (p.y + 0.35 * p.x) + 12.0 * fur_noise(p * 4.0) + 3.0 * fur_noise(p * 10.0));
		markings = fur_edge(veins - 0.55);
		accent = fur_edge(-0.68 - veins);
	} else if (fur_pattern == 13) {
		float streaks = fur_noise(vec3(p.x * 16.0, p.y * 23.0, (p.z + p.y) * 5.0));
		markings = fur_edge(streaks - 0.56);
		accent = fur_edge(0.34 - streaks);
	} else if (fur_pattern == 14) {
		float eyes = length((vec3(x, p.yz) - vec3(0.40, 1.34, 0.30)) / vec3(0.19, 0.115, 0.25));
		float ears = min(p.y - 1.43, -0.035 - p.z);
		float shoulders = min(0.81 - p.y, p.y - 0.52 + 0.70 * x);
		accent = fur_edge(p.y - 0.87);
		markings = max(fur_edge(1.0 - eyes), max(fur_edge(ears), fur_edge(shoulders)));
		return mix(mix(coat_color, fur_accent, accent), fur_markings, markings);
	}
	return mix(mix(coat_color, fur_markings, markings), fur_accent, accent);
}

void vertex() {
	// glTF stores linear vertex colors. Compatibility's coat uniforms are sRGB.
	if (OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(1.055 * pow(COLOR.rgb, vec3(1.0 / 2.4)) - 0.055,
			12.92 * COLOR.rgb, lessThanEqual(COLOR.rgb, vec3(0.0031308)));
	}
	clay_position = VERTEX * 3.5;
	vec3 weights = pow(abs(NORMAL), vec3(4.0));
	grain_weights = weights / max(dot(weights, vec3(1.0)), 0.001);
	face_position = VERTEX.xy;
	forward_normal = NORMAL.z;
	bend_forepaw(VERTEX, NORMAL);
}

void fragment() {
	// Use the sculpt's painted shadows and highlights over the selected coat.
	float shade = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	float base = dot(baked_coat, vec3(0.2126, 0.7152, 0.0722));
	vec3 fur = coat_color;
	if (fur_pattern != 0) {
		fur = patterned_fur(clay_position / 3.5);
	}
	ALBEDO = clamp(fur * COLOR.rgb / baked_coat, vec3(0.0), vec3(1.0));
	if (has_makeup) {
		vec2 uv = (face_position - makeup_top_left) * vec2(1.0, -1.0) / makeup_width;
		vec4 paint = texture(makeup, uv);
		ALBEDO = mix(ALBEDO, paint.rgb * clamp(shade / base, 0.6, 1.25),
			paint.a * smoothstep(0.0, 0.35, forward_normal));
	}
	// Fine, matte grain on the clay fades naturally into the mipmaps at town scale.
	float grain = dot(grain_weights, vec3(texture(clay_grain, clay_position.yz).r,
		texture(clay_grain, clay_position.zx).r, texture(clay_grain, clay_position.xy).r)) - 0.5;
	ALBEDO *= 1.0 + grain * (OUTPUT_IS_SRGB ? 0.050 : 0.11);
	ROUGHNESS = 0.86 + 0.055 * grain;
	SPECULAR = 0.23;
	if (skin_glow > 0.0 || face_mask > 0.0) {
		vec2 face = vec2(abs(face_position.x), face_position.y);
		float front = smoothstep(0.0, 0.55, forward_normal);
		float cheek = exp(-dot((face - vec2(0.27, 1.24)) / vec2(0.17, 0.084),
			(face - vec2(0.27, 1.24)) / vec2(0.17, 0.084)));
		float forehead = exp(-dot((face_position - vec2(-0.10, 1.47)) / vec2(0.24, 0.14),
			(face_position - vec2(-0.10, 1.47)) / vec2(0.24, 0.14)));
		float glow = skin_glow * front * max(cheek, forehead * 0.78) * (1.0 - face_mask);
		EMISSION = glow * vec3(0.18, 0.117, 0.071);
		ROUGHNESS -= glow * 0.25;
		SPECULAR += glow * 0.26;
		float outline = length((face_position - vec2(0.0, 1.31)) / vec2(0.415, 0.27));
		float eye = length((face - vec2(0.406, 1.35)) / vec2(0.103, 0.065));
		float muzzle = length((face_position - vec2(0.0, 1.20)) / vec2(0.251, 0.22));
		float spread = smoothstep(face.x - 0.09, face.x + 0.04, face_mask * 0.50 - 0.06);
		float mask = (1.0 - smoothstep(0.93, 1.0, outline)) * smoothstep(0.93, 1.02, min(eye, muzzle));
		ALBEDO = mix(ALBEDO, vec3(0.29, 0.68, 0.44) * clamp(shade / base, 0.7, 1.16),
			mask * front * spread * smoothstep(0.0, 0.16, face_mask));
	}
}

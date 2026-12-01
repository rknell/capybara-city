shader_type sky;

uniform vec3 sun_direction = vec3(0.0, 0.6, -0.8);
uniform float sun_radius = .028;
uniform float sun_horizon = 0.0;
uniform vec3 moon_direction = vec3(0.0, -0.8, 0.6);
uniform float moon_phase = 0.0;
uniform float daylight = 1.0;
uniform float dusk = 0.0;
uniform float stars_visible = 0.0;
uniform float cloud = 0.0;

float hash_cell(vec2 cell) {
	vec3 p = fract(vec3(cell.xyx) * vec3(.1031, .11369, .13787));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

void sky() {
	vec3 ray = normalize(EYEDIR);
	float height = smoothstep(-.025, .84, ray.y);
	float horizon = exp(-max(0.0, ray.y + .018) * 6.4);
	vec3 low_day = vec3(.81, .79, .66);
	vec3 high_day = vec3(.37, .58, .74);
	vec3 low_night = vec3(.115, .121, .190);
	vec3 high_night = vec3(.026, .037, .091);
	vec3 air = mix(mix(low_night, high_night, height), mix(low_day, high_day, height), daylight);
	float toward_sunset = pow(max(dot(ray, normalize(vec3(sun_direction.x, .02, sun_direction.z))), 0.0), 2.4);
	vec3 dusk_horizon = mix(vec3(.83, .12, .049), vec3(1.0, .18, .009), toward_sunset);
	vec3 dusk_color = mix(dusk_horizon, vec3(.32, .16, .31), smoothstep(.035, .50, ray.y));
	float dusk_strength = min(1.0, .30 + horizon * .54 + toward_sunset * .43);
	air = mix(air, dusk_color, dusk * dusk_strength);
	air = mix(air, vec3(.38, .43, .51), cloud * .66);

	float sun_angle = length(ray - sun_direction);
	float glow = exp(-sun_angle * (5.3 - dusk * 1.4));
	float sun_disc = (1.0 - smoothstep(sun_radius * .955, sun_radius, sun_angle))
		* smoothstep(sun_horizon, sun_horizon + .0008, ray.y);
	float glow_up = smoothstep(-.12, .018, sun_direction.y);
	vec3 warm = mix(vec3(1.0, .90, .59), vec3(1.0, .32, .045), dusk);
	air += warm * glow * glow_up * (.19 + .16 * dusk) * (1.0 - cloud * .9);
	float upper_disc = smoothstep(-sun_radius, sun_radius, ray.y - sun_direction.y);
	vec3 sunset_disc = mix(vec3(1.28, .40, .048), vec3(1.52, .87, .26), upper_disc);
	vec3 sun_color = mix(vec3(1.18, 1.06, .70), sunset_disc, dusk);
	air = mix(air, sun_color, sun_disc * (1.0 - cloud * .91));

	vec2 lattice = SKY_COORDS * vec2(280.0, 148.0);
	vec2 cell = floor(lattice);
	float seed = hash_cell(cell);
	vec2 star_at = vec2(hash_cell(cell + vec2(113.0, 27.0)), hash_cell(cell + vec2(63.0, 127.0)));
	float star_dist = length(fract(lattice) - (.23 + .54 * star_at));
	float star_radius = mix(.050, .135, pow(seed, 8.0));
	float point = (1.0 - smoothstep(star_radius * .35, star_radius, star_dist)) * step(.963, seed);
	float halo = exp(-star_dist * 20.0) * step(.995, seed);
	air += vec3(.82, .90, 1.0) * (point * .77 + halo * .46) * stars_visible
		* smoothstep(.018, .27, ray.y) * (1.0 - cloud * .92);

	vec3 moon_right = normalize(cross(vec3(0.0, 1.0, 0.0), moon_direction));
	vec3 moon_up = cross(moon_direction, moon_right);
	vec2 disc_point = vec2(dot(ray, moon_right), dot(ray, moon_up)) / .025;
	float radius = length(disc_point);
	float facing = step(.95, dot(ray, moon_direction));
	float moon_disc = (1.0 - smoothstep(.96, 1.02, radius)) * facing;
	vec3 normal = vec3(disc_point, sqrt(max(0.0, 1.0 - radius * radius)));
	float phase_angle = moon_phase * TAU;
	vec3 light = vec3(sin(phase_angle), 0.07 * abs(sin(phase_angle)), -cos(phase_angle));
	float lit = smoothstep(-.038, .037, dot(normal, light));
	float moonlight = smoothstep(-.035, .045, moon_direction.y) * (1.0 - cloud * .91);
	float seas = .87 + .07 * sin(disc_point.x * 8.1 + sin(disc_point.y * 8.4)) + .06 * cos(disc_point.y * 13.0 - disc_point.x * 7.0);
	air = mix(air, vec3(.91, .92, .80) * seas, moon_disc * moonlight * lit * mix(.98, .56, daylight));
	air += vec3(.58, .63, .78) * exp(-radius * 2.7) * (1.0 - cos(phase_angle)) * .062 * facing * moonlight;
	COLOR = air;
}

shader_type spatial;
render_mode cull_back;
uniform vec4 tint : source_color = vec4(0.59,0.91,0.81,1.0);
uniform vec2 contact = vec2(0.0);
uniform vec3 pull = vec3(0.0);
uniform float fluffy = 0.0;
uniform float glitter = 0.0;
varying vec2 flake_uv;
float noise_id(vec2 cell) {
 return fract(sin(dot(cell,vec2(41.23,73.71))) * 4375.39);
}
void vertex() {
 flake_uv = VERTEX.xz;
	float w = exp(-7.8 * dot(VERTEX.xz-contact,VERTEX.xz-contact));
	float top = smoothstep(-0.45,0.24,VERTEX.y);
	vec3 gradient = vec3(-15.6 * (VERTEX.x-contact.x)*w*top, w*(1.0-top), -15.6*(VERTEX.z-contact.y)*w*top);
	NORMAL = normalize(NORMAL - gradient * dot(NORMAL,pull) / max(0.3,1.0+dot(gradient,pull)));
	VERTEX += pull * w * top;
	VERTEX.xz *= 1.0 + 0.11 * max(0.0,-pull.y) * w;
}
void fragment() {
	float rim = pow(1.0 - max(dot(NORMAL,VIEW),0.0), 2.8);
	ALBEDO = mix(tint.rgb,vec3(0.94,1.0,0.98),0.35*rim);
	ROUGHNESS = mix(0.17,0.53,fluffy);
 if (glitter > 0.0) {
  vec2 grid = flake_uv * 83.0;
  vec2 cell = floor(grid);
  float seed = noise_id(cell);
  vec2 p = fract(grid) - (0.12 + 0.76 * vec2(seed,noise_id(cell.yx+18.0)));
  float aa = clamp(length(fwidth(grid)),0.035,0.32);
  float fleck = (1.0-smoothstep(0.13,0.13+aa,length(p))) * step(seed,0.19+0.78*glitter);
  float flash = pow(max(0.0,cos(seed*54.0 + dot(NORMAL,VIEW)*11.0 + VIEW.x*8.0 + dot(pull,vec3(2.0)))),8.0);
  vec3 foil = 0.62+0.38*cos(6.283*(seed+vec3(0.0,0.32,0.65))+VIEW.y);
  float rays = max(exp(-38.0*abs(p.x)-6.0*abs(p.y)),exp(-38.0*abs(p.y)-6.0*abs(p.x)));
  float star = rays*flash*step(0.86,seed)*glitter;
  ALBEDO = mix(ALBEDO,foil,fleck*0.78);
  EMISSION = foil*fleck*(0.24+3.8*flash) + vec3(2.4)*star;
 }
 SPECULAR = 0.84;
	ALPHA = min(1.0,tint.a+rim*0.35);
}

shader_type spatial;
uniform vec4 coat : source_color = vec4(.5,.32,.20,1.);
uniform bool nail = false;
uniform float grip = 0.0;
varying vec3 local;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);
}
float noise(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() {
	local=VERTEX;
	float tip=1.0-smoothstep(-.015,.068,local.z);
	VERTEX.y-=.012*grip*tip*tip;
	VERTEX.x*=1.0-.09*grip*tip;
}
void fragment() {
	float hair=noise(vec2((local.x+.18*local.y+.04*local.z)*2300.,local.z*150.));
	float mottling=noise(local.xz*74.);
	float wrist=smoothstep(-.015,.21,local.z);
	vec3 fur=mix(coat.rgb*.28,coat.rgb*.82,wrist)*(.69+.55*hair+.22*mottling);
	ALBEDO=nail ? mix(vec3(.023,.020,.019),vec3(.057,.048,.044),hair) : fur;
	ROUGHNESS=nail ? .37+.13*mottling : .82;
	SPECULAR=nail ? .53 : .23;
}

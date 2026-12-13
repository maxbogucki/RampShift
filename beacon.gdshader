shader_type spatial;
render_mode unshaded;
// Vertical prismatic ribs and concentric bands around a rotating reflector.
uniform vec2 axis;
uniform float intensity;
varying vec3 lens;
void vertex(){ lens=VERTEX; }
void fragment(){
	float radial=length(lens.xz);
	vec2 normal=lens.xz/max(radial,.001);
	float beam=max(dot(normal,axis),0.);
	float band=cos(lens.y*76.);
	float ridges=cos(atan(normal.y,normal.x+.000001)*28.);
	float fresnel=(1.-smoothstep(.35,.5,abs(lens.y)))*(.88+.12*ridges);
	vec3 amber=mix(vec3(.55,.094,.009),vec3(1.,.42,.025),.33+.18*band+.12*ridges);
	vec3 hot=vec3(1.,.78,.28)*pow(beam,6.)*fresnel;
	ALBEDO=amber+intensity*(hot+vec3(.46,.16,.03)*fresnel);
}

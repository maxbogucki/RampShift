shader_type spatial;
varying vec3 local;
uniform float distance_m=0.;
void vertex(){local=VERTEX;}
void fragment(){
	float t=atan(local.z,local.x)+distance_m/.065;
	float ring=smoothstep(.4,.49,abs(fract(local.y*8.)-.5));
	float stripe=smoothstep(.83,.94,cos(t*2.));
	ALBEDO=mix(vec3(.41,.5,.56),vec3(.073,.098,.109),ring*.82+stripe*.43);
	ROUGHNESS=.29+.32*ring;
	METALLIC=.6;
}

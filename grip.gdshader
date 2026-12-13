shader_type spatial;
varying vec3 local;
void vertex(){local=VERTEX;}
void fragment(){
	float theta=atan(local.z,local.x);
	float index=1.-smoothstep(.078,.084,abs(theta));
	float grain=fract(52.982*fract(dot(floor(local*620.),vec3(.06711,.00584,.138))));
	float grooves=smoothstep(.75,.93,sin(94.*theta))*smoothstep(.014,.018,local.y);
	ALBEDO=mix(vec3(.05,.069,.087)*(.88+.24*grain-.34*grooves),vec3(.95,.56,.11),index);
	EMISSION=vec3(.018,.027,.037)*(1.-index)*(.9+grain*.2);
	ROUGHNESS=.61+.14*grain;
}

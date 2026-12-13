shader_type spatial;
render_mode unshaded;
uniform float speed;
uniform float cap;
varying vec2 face;
void vertex(){
	face=vec2(VERTEX.z+.5,.5-VERTEX.y);
}
void fragment(){
	vec2 uv=face;
	vec3 base=mix(vec3(.037,.095,.14),vec3(.019,.047,.094),uv.y);
	float bar=(uv.x-.056)*20.;
	if(uv.y>.075 && uv.y<.17 && bar>=0. && bar<18. && fract(bar)<.81){
		float tick=floor(bar);
		vec3 ink=(cap>0. && tick>=cap)?vec3(.98,.3,.15):vec3(.19,.93,.77);
		base=tick<speed?ink:mix(base,ink,.21);
	}
	ALBEDO=base;
}

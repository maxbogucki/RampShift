shader_type spatial;
uniform vec3 paint:source_color;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float rand(vec2 p){
	vec3 a=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec2 p=world.xz;
	float fine=rand(floor(p*67.));
	float chip=rand(floor(p*21.));
	float coarse=rand(floor(p*vec2(4,10)));
	float fade=1.-smoothstep(9.,36.,distance(CAMERA_POSITION_WORLD,world));
	float weathered=mix(.9,.64+.23*coarse+.20*fine,fade);
	vec2 slab=abs(fract((p+vec2(2.7,.8))/5.8)-.5);
	float seam=smoothstep(.495,.499,max(slab.x,slab.y));
	float wear=smoothstep(.69,.85,chip*.42+coarse*.36+fine*.22);
	ALBEDO=mix(paint*weathered,vec3(.09,.11,.14),max(seam,wear*fade));
	ROUGHNESS=.49+.13*chip;
}

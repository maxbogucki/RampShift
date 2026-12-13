shader_type spatial;
render_mode blend_mix, depth_draw_never;
uniform float wet=0.;
uniform float sweep=0.;
uniform float cycle=0.;
varying vec2 pane;
vec2 hash22(vec2 p){
	vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.xx+a.yz)*a.zy);
}
void vertex(){
	pane=VERTEX.zy*vec2(1.473,.87)+vec2(.19,.414);
}
void fragment(){
	float shine=0.;
	float pool=0.;
	if(wet>.0){
		float bearing=atan(pane.y,pane.x);
		float radius=length(pane);
		float arc=step(.19,radius)*step(radius,.795)*step(.09,bearing)*step(bearing,2.28);
		// Each half-cycle clears only the area the blade has traversed.
		float distance_from_blade=abs(bearing-sweep);
		float fresh=smoothstep(.0,.58,distance_from_blade);
		float exposure=mix(1.,fresh,arc);
		for(int i=0;i<2;i++){
			float layer=float(i);
			vec2 uv=pane*(49.+layer*73.);
			uv.y-=cycle*(.61+layer*.3);
			vec2 id=floor(uv);
			vec2 jitter=hash22(id);
			vec2 delta=fract(uv)-.2-.6*jitter;
			delta.y*=.83;
			float r=.045+.137*hash22(id+6.).x;
			float keep=step(hash22(id+2.).y,wet*.58*exposure);
			float d=length(delta)/r;
			pool+=keep*(1.-smoothstep(.74,1.1,d));
			shine+=keep*(1.-smoothstep(.14,.52,length(delta/r-vec2(-.25,.36))));
		}
	}
	ALBEDO=mix(vec3(.25,.49,.59),vec3(.065,.19,.28),min(pool,1.));
	ROUGHNESS=.16;
	EMISSION=vec3(.54,.76,1.)*shine;
	ALPHA=min(.78,.096+pool*.23+shine*.46);
}

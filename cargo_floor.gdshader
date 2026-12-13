shader_type spatial;
render_mode cull_disabled;
// One continuous set of in-plane details, in metres in the airframe mesh.
varying vec3 local;
void vertex(){
	local=VERTEX;
}
float edge(float dist,float size,float filter_width){
	return 1.-smoothstep(size,size+filter_width,abs(dist));
}
void fragment(){
	if(local.y>4.285){
		// Curved liner, sacrificial kick plate and fasteners. Keep shadow
		// bands inside the hold even with the cargo door wide open.
		vec2 wall=vec2(local.x+4.,atan(local.y-4.56,abs(local.z)+.0001)*2.43);
		if(abs(local.x+4.42)<.002 || abs(local.x-22.85)<.002) wall=vec2(local.z,local.y-4.56);
		vec2 dist=abs(mod(wall+vec2(.38,.53),vec2(.76,1.06))-vec2(.38,.53));
		vec2 aa=max(fwidth(wall),vec2(.001));
		float joint=max(edge(dist.x,.005,aa.x),edge(dist.y,.006,aa.y));
		float fastener=edge(length(vec2(dist.x-.032,mod(wall.y+.089,.178)-.089)),.01,max(aa.x,aa.y));
		float foot=1.-smoothstep(4.81,4.819,local.y);
		float cap=edge(local.y-4.84,.018,aa.y);
		float grime=exp(-max(local.y-4.28,0.)*2.7);
		float rough=fract(52.982*fract(dot(floor(wall*vec2(31.,141.)),vec2(.06711,.005837))));
		vec3 panel=mix(vec3(.68,.706,.715),vec3(.28,.345,.42),foot);
		panel*=1.-(.035+.12*grime)*rough-.20*grime-.29*exp(-dist.x*22.);
		panel*=1.-.31*joint-.55*fastener*(1.-smoothstep(.007,.03,aa.x));
		ALBEDO=mix(panel,vec3(.62,.64,.68),cap);
		METALLIC=.12+.35*foot+.22*cap;
		ROUGHNESS=.59-.21*cap;
	}else{
		vec2 p=local.xz;
		vec2 aa=max(fwidth(p),vec2(.0004));
		float fade=1.-smoothstep(.009,.04,max(aa.x,aa.y));
		vec2 w=abs(mod(p+vec2(1.3,.45),vec2(2.6,.9))-vec2(1.3,.45));
		float joint=max(edge(w.x,.003,aa.x),edge(w.y,.003,aa.y));
		float slot=abs(abs(p.y)-1.98);
		float rail=edge(slot,.052,aa.y);
		float drain=edge(length(vec2(mod(p.x+.054,.108)-.054,slot)),.018,aa.x);
		float lane=edge(abs(abs(p.y)-.72),.16,aa.y)+edge(abs(abs(p.y)-1.44),.16,aa.y);
		lane*=step(1.63,p.x)*step(p.x,13.1);
		float rim=edge(abs(abs(p.x)-1.626),.032,aa.x)*step(abs(p.y),2.06);
		float hazard=smoothstep(-.07,.07,sin(p.y*38.+p.x*38.));
		float brushed=fract(52.982*fract(dot(floor(p*vec2(42.,710.)),vec2(.06711,.005837))));
		vec3 base=mix(vec3(.21,.248,.306),vec3(.142,.169,.214),lane);
		base=mix(base,vec3(.5,.54,.61),rail);
		base*=1.-fade*(.52*joint+.68*rail*drain+.115*(brushed-.5));
		base=mix(base,mix(vec3(.032,.037,.045),vec3(.94,.47,.06),hazard),rim*fade);
		ALBEDO=base;
		ROUGHNESS=.49+fade*(brushed-.5)*.11+lane*.1;
		METALLIC=.35;
	}
}

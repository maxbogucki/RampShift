shader_type spatial;
render_mode cull_disabled;
uniform vec3 ink:source_color;
uniform float serial=0.;
uniform float kind=0.;
float inside(vec2 p,vec2 size){
	vec2 d=abs(p)-size;
	return 1.-smoothstep(0.,max(.0001,fwidth(p.y)),max(d.x,d.y));
}
void fragment(){
	vec2 p=UV;
	vec3 paper=vec3(.86,.87,.81);
	vec3 black=vec3(.007,.011,.018);
	float shade=0.;
	// Printed strips on the job ticket. The bars are decorative and
	// the matching weight and bay are printed as live text on the mesh.
	float x=floor(p.x*119.);
	float bits=fract(sin(x*5.37+serial*.0381)*13181.71);
	float fade=1.-smoothstep(.006,.026,fwidth(p.x));
	float bars=mix(.39,step(.51,bits),fade);
	shade+=bars*inside(p-vec2(.36,.818),vec2(.315,.109));
	shade+=inside(p-vec2(.5,.666),vec2(.457,.009));
	shade+=inside(p-vec2(.699,.42),vec2(.006,.242));
	vec2 q=p-vec2(.845,.43);
	// Cartons get upright arrows, cases a fragile symbol, cold packs a snowflake.
	if(kind<.5){
		q.x=abs(q.x)-.049;
		shade+=inside(q-vec2(0.,.042),vec2(.009,.108));
		shade+=step(-.15,q.y)*step(q.y,-.047)*step(abs(q.x),.43*(q.y+.151));
		shade+=inside(p-vec2(.845,.603),vec2(.10,.012));
	}else if(kind<1.5){
		shade+=step(-.14,q.y)*step(q.y,-.027)*step(abs(q.x),.052-.22*q.y);
		shade+=inside(q-vec2(0.,.058),vec2(.009,.09));
		shade+=inside(q-vec2(0.,.147),vec2(.067,.011));
	}else{
		q.y*=.61;
		for(int i=0;i<3;i++){
			shade+=inside(q,vec2(.009,.101));
			q=mat2(vec2(.5,.866),vec2(-.866,.5))*q;
		}
	}
	vec3 color=mix(paper,ink,step(p.y,.14));
	ALBEDO=mix(color,black,clamp(shade,0.,1.));
	ROUGHNESS=.67;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, skip_vertex_transform;
uniform float speed=0.;
uniform float track=1.07;
uniform float axle=1.14;
uniform float intensity=1.;
uniform float seed=0.;
varying float amount;
float noise(float n){
	return fract(sin(n*12.781)*41781.423);
}
void vertex(){
	float i=float(INSTANCE_ID);
	float id=i+seed;
	float side=mod(i,2.)*2.-1.;
	float pair=mod(floor(i*.5),2.)*2.-1.;
	float speed01=clamp(abs(speed)/4.5,0.,1.);
	float life=fract(TIME*(2.7+noise(id)*2.5)+noise(id+275.));
	float age=life*.35;
	float distance_x=-speed*age*(.72+.59*noise(id+12.));
	float distance_z=age*(.31+noise(id+36.))*side*speed01;
	float height=age*(1.58+noise(id+748.)*.57)*speed01-4.9*age*age;
	vec3 base=vec3(pair*axle+distance_x,.026+height,track*side+distance_z+.19*(noise(id+179.)-.5));
	float fine=step(.45,noise(id+293.));
	float width=mix(.115,.014,fine)*(.72+life);
	vec3 cam=(MODELVIEW_MATRIX*vec4(base,1.)).xyz;
	cam.xy+=VERTEX.xy*width;
	VERTEX=cam;
	amount=(.13+.54*fine)*smoothstep(.06,.19,life)*(1.-life)*intensity*speed01*step(.0,height);
}
void fragment(){
	vec2 q=UV-.5;
	ALBEDO=vec3(.61,.79,.93);
	ALPHA=amount*(1.-smoothstep(.0,.24,dot(q,q)));
}

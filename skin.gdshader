shader_type spatial;
render_mode cull_disabled;
uniform vec3 paint:source_color;
varying vec3 p;
void vertex(){p=VERTEX;}
float seam(float x,float w){
	float aa=max(.001,fwidth(x));
	return (1.-smoothstep(w,w+aa,abs(fract(x+.5)-.5)))*min(1.,w*2./aa);
}
float rand(vec2 p2){
	return fract(52.982*fract(dot(p2,vec2(.06711056,.00583715))));
}
void fragment(){
	vec3 n=normalize(NORMAL)*(FRONT_FACING?1.:-1.);
	NORMAL=n;
	float theta=atan(p.y-4.56,abs(p.z)+.00001);
	vec2 uv=vec2(p.x+1.78,theta*2.64);
	float mask=step(abs(p.z),2.54)*step(1.88,p.y);
	float joints=seam(uv.x/1.78,.0027)+seam(uv.y/1.08,.0036);
	float studs=seam((uv.x+.036)/1.78,.0027)*seam(uv.y/.089,.09);
	float rivet=seam((uv.y+.036)/1.08,.0042)*seam(uv.x/.089,.09);
	float panel=rand(floor(uv/vec2(1.78,1.08)));
	float wear=rand(floor(uv*vec2(160.,5.)));
	float rivets=min(1.,(studs+rivet)*.61+joints*.31);
	float grime=.065*(panel-.5)+.036*(wear-.5)+.032*(rand(floor(uv*490.))-.5);
	ALBEDO=paint*(1.-mask*(rivets+grime));
	ROUGHNESS=.38+mask*(.1*panel+.12*joints);
	METALLIC=.17;
}

shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment(){
	vec2 d=abs(UV-.5)*2.;
	float edge=pow(pow(d.x,3.)+pow(d.y,3.),.333);
	ALBEDO=vec3(.002,.005,.008);
	ALPHA=.8*(1.-smoothstep(.35,1.,edge));
}

shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform vec3 tint:source_color;
uniform float amount=1.;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(
		vec4(INV_VIEW_MATRIX[0].xyz*length(MODEL_MATRIX[0].xyz),0.),
		vec4(INV_VIEW_MATRIX[1].xyz*length(MODEL_MATRIX[1].xyz),0.),
		vec4(INV_VIEW_MATRIX[2].xyz*length(MODEL_MATRIX[2].xyz),0.),
		MODEL_MATRIX[3]);
}
void fragment(){
	vec2 d=abs(UV-.5)*2.;
	float r=length(d);
	float flare=.12*exp(-d.y*65.)*(1.-smoothstep(.0,1.,d.x));
	ALBEDO=tint;
	ALPHA=amount*(.47*exp(-7.*r)+flare+.28*exp(-23.*r));
}

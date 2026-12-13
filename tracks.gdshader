shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float seconds;
varying float opacity;
varying vec2 ground;
void vertex(){
	float age=seconds-INSTANCE_CUSTOM.r;
	opacity=(1.-smoothstep(.3,6.5,age))*.225;
	ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	float edge=abs(UV.y-.5)*2.;
	float ribs=.86+.14*cos(UV.y*25.13)*(1.-smoothstep(.02,.12,fwidth(UV.y)));
	float footprint=1.-smoothstep(.65,.99,edge);
	float damp=.84+.16*sin(ground.x*27.+sin(ground.y*31.));
	ALBEDO=vec3(.007,.018,.023);
	ALPHA=footprint*ribs*damp*opacity;
}

shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform;
uniform float storm=0.;
uniform vec2 tug;
uniform float heading;
varying float opacity;
float rand(float n){return fract(sin(n*13.17+3.4)*4375.32);}
void vertex(){
	float id=float(INSTANCE_ID);
	vec3 p=vec3(rand(id),rand(id+2917.),rand(id+6397.))*vec3(36.,17.,36.);
	vec3 wind=vec3(1.7+storm*2.9,-10.1-rand(id+901.)*3.,.6);
	p+=wind*mod(TIME,600.);
	vec3 span=vec3(36.,17.,36.);
	p=mod(p-CAMERA_POSITION_WORLD+.5*span,span)-.5*span+CAMERA_POSITION_WORLD;
	vec2 local=p.xz-tug;
	float c=cos(heading),s=sin(heading);
	vec2 cab=vec2(dot(local,vec2(c,s)),dot(local,vec2(-s,c)));
	bool covered=(p.x>-9.&&p.x<31.&&abs(p.z)<2.55&&p.y<7.3)
		||(abs(cab.x-.56)<1.&&abs(cab.y)<.91&&p.y<2.16)
		||(p.x< -21.&&p.z>13.7&&p.y<6.6)
		||(abs(p.x)<1.75&&p.z>1.2&&p.z<4.4&&p.y<7.);
	float dist=distance(p,CAMERA_POSITION_WORLD);
	opacity=covered||p.y<.05?0.:(.23+.19*storm)*smoothstep(.3,2.,dist)*(1.-smoothstep(10.,18.,dist));
	vec3 offset=wind*VERTEX.y*.024+INV_VIEW_MATRIX[0].xyz*VERTEX.x*.013;
	VERTEX=(VIEW_MATRIX*vec4(p+offset,1.)).xyz;
}
void fragment(){
	ALBEDO=vec3(.72,.84,.98);
	ALPHA=opacity*(1.-abs(UV.y*2.-1.));
}

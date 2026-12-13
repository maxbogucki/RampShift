shader_type spatial;
render_mode unshaded,blend_add,cull_front,depth_draw_never,depth_test_disabled,fog_disabled;
// The back of each bounding box supplies the end of a camera ray.
// Clip it to the first opaque surface so light stays behind the fuselage.
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tone : source_color;
uniform float density = 0.1;
varying vec3 source;
varying float side;
void vertex() {
	source = MODEL_MATRIX[3].xyz + vec3(0.,7.5,-sign(MODEL_MATRIX[2].z)*5.);
	side = sign(MODEL_MATRIX[2].z);
}
void fragment(){
	vec3 ray = (INV_VIEW_MATRIX * vec4(VERTEX,0.)).xyz;
	float far_t=length(ray);
	ray/=far_t;
	vec3 delta=CAMERA_POSITION_WORLD-source;
	float z=texture(scene_depth,SCREEN_UV).r;
	vec4 view=INV_PROJECTION_MATRIX*vec4(vec3(SCREEN_UV,z)*2.-1.,1.);
	float end_t=min(far_t,length(view.xyz)/max(.00001,view.w));
	// Shear so the center of the oblique floodlight stays on the local Y axis.
	delta.z+=delta.y*side*.67;
	ray.z+=ray.y*side*.67;
	vec3 inv=(2.*step(vec3(0.),ray)-1.)/max(abs(ray),vec3(.00001));
	vec3 lo=(vec3(-8.,-15.,-8.)-delta)*inv;
	vec3 hi=(vec3(8.,0.,8.)-delta)*inv;
	vec3 enter=min(lo,hi);
	vec3 leave=max(lo,hi);
	float a=max(0.,max(enter.x,max(enter.y,enter.z)));
	float b=min(end_t,min(leave.x,min(leave.y,leave.z)));
	if (b<=a) discard;
	// Perspective division maps the tapered beam to a unit cylinder.
	// Only integrate the chord inside it, even at grazing angles.
	vec3 p0=delta+a*ray;
	vec3 p1=delta+b*ray;
	float r0=1.62-.417*p0.y;
	float r1=1.62-.417*p1.y;
	vec2 start=p0.xz/r0;
	vec2 path=p1.xz/r1-start;
	float k=dot(path,path);
	float u0=0.;
	float u1=1.;
	if(k>.00001){
		float mid=-dot(start,path)/k;
		vec2 closest=start+path*mid;
		float half_width=sqrt(max(0.,1.-dot(closest,closest))/k);
		u0=max(0.,mid-half_width);
		u1=min(1.,mid+half_width);
		if(u1<=u0) discard;
	}
	// In these coordinates the Jacobian cancels inverse-square falloff.
	float weight=(b-a)*(u1-u0)/(8.*r0*r1);
	float value=0.;
	for(int i=0;i<8;i++){
		float u=mix(u0,u1,(float(i)+.5)/8.);
		vec2 q=start+path*u;
		float y=mix(p0.y*r1,p1.y*r0,u)/mix(r1,r0,u);
		float falloff=max(0.,1.-dot(q,q));
		value+=falloff*falloff*smoothstep(-15.,-8.,y)*smoothstep(0.,.9,-y);
	}
	ALBEDO=tone;
	ALPHA=clamp(value*weight*density,0.,.45);
}

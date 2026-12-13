shader_type spatial;
render_mode unshaded;
uniform vec2 levels;
uniform float secured;
varying vec2 p;
void vertex(){ p=VERTEX.xy+.5; }
void fragment(){
	float h=mix(levels.x,levels.y,step(.5,p.x));
	float x=abs(fract(p.x*2.)-.5);
	float y=(p.y-.1)/.8;
	float bar=step(x,.32)*step(0.,y)*step(y,1.);
	float marker=1.-smoothstep(.028,.061,abs(y-h));
	float grid=1.-smoothstep(.02,.125,abs(fract(y*10.+.5)-.5));
	vec3 ink=mix(vec3(1.,.41,.073),vec3(.13,.91,.72),secured);
	ALBEDO=vec3(.018,.057,.073)+bar*(vec3(.13,.23,.26)*(.39+.32*grid)+ink*.31*step(y,h))+ink*marker*step(x,.45);
}

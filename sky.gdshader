shader_type sky;
uniform float dawn=0.;
uniform vec3 source_axis=vec3(-.381,.731,.565);
uniform float overcast=0.;
uniform float daylight=0.;
float hash(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float field(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void sky(){
	vec3 d=EYEDIR;
	float v=max(0.,d.y);
	vec2 q=d.xz*3./(v+.095);
	float clouds=field(q)*.5+field(q*2.4)*.25+field(q*5.)*.15+field(q*12.)*.1;
	// The horizon fades into a low industrial skyline. Fade the projected
	// cloud field before it can streak vertically below the horizon.
	clouds=mix(.49,clouds,smoothstep(.0,.074,v));
	vec3 zenith=mix(vec3(.003,.009,.026),vec3(.073,.29,.58),daylight);
	vec3 edge=mix(vec3(.092,.113,.2),vec3(.69,.84,1.),daylight);
	vec3 base=mix(zenith,edge,exp(-7.*v));
	float haze=exp(-23.*abs(v-.017));
	vec3 amber=vec3(.29,.11,.034)*haze*(.15+.85*max(0.,-d.x));
	vec3 layer=mix(vec3(.023,.034,.061),vec3(.93,.96,1.),daylight);
	vec3 color=mix(base,layer,smoothstep(.38,.82,clouds)*.83)+amber*(1.-daylight);
	// The disc and its aureole share the light direction used by the
	// shadow pass. Chord distance stays accurate at small angular sizes.
	float angle=length(d-source_axis);
	float glow=exp(-3.8*angle);
	vec3 sunrise=mix(vec3(.26,.26,.48),vec3(1.,.46,.22),exp(-4.*v));
	sunrise+=glow*vec3(1.,.6,.28);
	color=mix(color,mix(sunrise,vec3(.43,.36,.47),smoothstep(.47,.9,clouds)*.86),dawn);
	vec3 grey=mix(vec3(.052,.073,.117),vec3(.61,.69,.77),daylight);
	color=mix(color,grey*(1.22-.46*clouds),overcast);
	float clear=1.-smoothstep(.52,.81,clouds);
	float sky_window=(1.-smoothstep(.08,.47,overcast))*(.19+.81*clear);
	if(daylight>.5){
		vec3 light=mix(vec3(1.,.89,.72),vec3(1.,.49,.18),dawn);
		float edge_light=smoothstep(.44,.65,clouds)*(1.-smoothstep(.65,.83,clouds));
		color+=light*(.34*glow+.33*edge_light*glow)*(1.-overcast);
		color+=light*sky_window*(6.*(1.-smoothstep(.005,.009,angle))+.7*exp(-25.*angle));
	}else{
		// Faint points fade near the light pollution of the horizon.
		vec2 coord=d.xz*185./(1.+v);
		vec2 cell=floor(coord);
		float star=hash(cell);
		vec2 center=vec2(hash(cell+12.),hash(cell-18.))*.6+.2;
		float spot=1.-smoothstep(.014,.19,distance(fract(coord),center));
		color+=vec3(.43,.56,.75)*spot*smoothstep(.982,1.,star)*smoothstep(.09,.45,v)*sky_window;
		float moon=1.-smoothstep(.006,.009,angle);
		color+=vec3(.54,.73,1.)*(1.5*moon+.16*exp(-22.*angle)+.035*glow)*sky_window;
	}
	if(d.y<.046){
		float bearing=atan(d.z,d.x)*.15915494+.5;
		float district=field(vec2(bearing*61.,9.));
		float block=floor(bearing*512.);
		float roof=.002+.022*district*district+.012*hash(vec2(block,1.));
		float mask=1.-smoothstep(roof-.001,roof+.001,d.y);
		vec3 distant=mix(vec3(.018,.024,.048),vec3(.29,.41,.55),daylight);
		distant=mix(distant,color,.31+overcast*.4);
		vec2 cell=vec2(bearing*4096.,d.y*235.);
		float lights=step(.88,hash(floor(cell)))*step(.002,d.y);
		lights*=1.-smoothstep(.09,.37,length(fract(cell)-.5));
		distant+=lights*vec3(.53,.29,.11)*(1.-daylight)*(1.-overcast*.76);
		color=mix(color,distant,mask);
	}
	COLOR=color;
}

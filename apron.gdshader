shader_type spatial;
uniform sampler2D mirror_image: source_color, filter_linear,repeat_disable;
uniform float mirror_strength=0.;
uniform float rain=0.;
uniform float daylight=0.;
uniform vec3 tug;
uniform float beacon;
uniform vec2 tail_status;
uniform float deck_height;
uniform vec4 platform_lights;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float hash(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float grain(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
float streak(vec2 p,vec2 light,float distance_scale){
	vec2 q=(p-light)*distance_scale;
	return 1./(1.+dot(q,q));
}
void fragment(){
	vec2 p=world.xz;
	float noise=grain(p*66.);
	float grit=grain(p*14.);
	float g=grain(p*2.7)*.14+grain(p*.66)*.26+grain(p*.28)*.45+grit*.15;
	float clear_day=daylight*(1.-rain);
	float wet=smoothstep(.41,.57,g+.063*rain-.073*clear_day);
	vec2 slab=abs(fract((p+vec2(2.7,.8))/5.8)-.5);
	float edge=max(slab.x,slab.y);
	float seam=smoothstep(.496,.499,edge+.001*grit);
	float stain=smoothstep(.455,.498,edge+.008*noise);
	float rubber=0.;
	for(int i=-1;i<=1;i+=2){
		float w=p.y-12.+float(i)*.89+sin(.23*p.x)*.05;
		rubber+=.32*exp(-abs(w)*9.)+.11*exp(-abs(w+.27)*6.);
	}
	float texture_factor=.68+.3*noise+.17*grit-.78*seam-.18*stain-.23*wet+.13*hash(floor((p+vec2(2.7,.8))/5.8))-rubber;
	// Pale, exposed aggregate in dry zones. Water hides the dry finish.
	vec3 concrete=mix(vec3(.17,.19,.22),vec3(.404,.4,.393),clear_day*(1.-wet*.66));
	ALBEDO=concrete*max(.05,texture_factor);
	ROUGHNESS=mix(.68,.19,wet)+noise*.08;
	METALLIC=.18;
	vec3 ray=reflect(normalize(world-CAMERA_POSITION_WORLD),normalize(vec3(.015*(grit-.5),1.,.021*(noise-.5))));
	vec2 reflected=p+ray.xz*15./max(.03,ray.y);
	reflected+=vec2(grit-.5,noise-.5)*vec2(1.2,13.);
	vec3 glow=vec3(0.);
	for(int i=0;i<5;i++){
		vec2 light=vec2(-45.+float(i)*22.,-13.);
		glow+=vec3(.59,.76,1.)*streak(reflected,light,.5);
	}
	glow+=vec3(1.,.53,.21)*(streak(reflected,vec2(-31.,26.),.5)+streak(reflected,vec2(17.,26.),.5));
	vec2 reflected_dir=ray.xz/max(.04,ray.y);
	vec2 work=p+reflected_dir*(deck_height+1.1)+vec2(grit-.5,noise-.5)*vec2(.7,3.9);
	glow+=vec3(1.,.49,.13)*streak(work,platform_lights.xy,1.55);
	glow+=vec3(.29,.52,.98)*streak(work,platform_lights.zw,1.35);
	work=p+reflected_dir*6.3+vec2(grit-.5,noise-.5)*vec2(.7,3.9);
	for(int i=0;i<3;i++){
		glow+=vec3(1.,.6,.32)*streak(work,vec2(-26.-float(i)*4.,14.6),.93);
	}
	vec2 ripple=vec2(grit-.5,noise-.5);
	vec2 cab=p+reflected_dir*2.26+ripple*vec2(.5,1.26);
	vec2 lamps=p+reflected_dir*.758+ripple*vec2(.3,.85);
	vec2 heading=vec2(cos(tug.z),sin(tug.z));
	vec2 flank=vec2(-heading.y,heading.x);
	glow+=vec3(1.,.36,.05)*streak(cab,tug.xy+heading*.32,2.9)*beacon;
	for(int i=-1;i<=1;i+=2){
		vec2 pt=tug.xy+flank*float(i)*.56;
		glow+=vec3(1.,.71,.24)*streak(lamps,pt+heading*1.51,4.);
		vec2 tail=tug.xy-heading*1.535;
		glow+=vec3(.75,.03,.005)*streak(lamps,tail+flank*float(i)*.573,4.6)*tail_status.x;
		if(tail_status.y>.5) glow+=vec3(.86,.81,.65)*streak(lamps,tail+flank*float(i)*.45,3.4);
	}
	float film=0.;
	vec3 mirror=vec3(0.);
	if(mirror_strength>0.){
		vec2 mirror_uv=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
		vec2 wave=vec2(grain(p*vec2(6.,27.)),grain(p*vec2(2.,16.)))-.5;
		float reach=1.-smoothstep(5.,21.,length(world-CAMERA_POSITION_WORLD));
		if(rain>0. && reach>0.){
			// Randomize the impact point for each new drop. Limit the
			// diameter so an expanding wave never crosses a cell seam.
			vec2 cell=mat2(vec2(.8,.6),vec2(-.6,.8))*p*2.25;
			vec2 tile=floor(cell);
			float clock=TIME*(1.5+.9*hash(tile))+hash(tile+31.);
			float phase=fract(clock);
			vec2 id=tile+floor(clock)*vec2(8.13,5.07);
			vec2 center=fract(cell)-.5-(vec2(hash(id),hash(id+18.))-.5)*.42;
			float radius=length(center);
			float band=radius-.265*phase;
			float pulse=cos(band*111.)*(1.-smoothstep(.014,.071,abs(band)));
			float ring=pulse*smoothstep(0.,.08,phase)*(1.-smoothstep(.25,1.,phase));
			wave+=center/max(radius,.01)*ring*reach*wet*.87;
		}
		mirror_uv+=(wave+vec2(noise-.5,grit-.5)*.44)*vec2(.008,.033)*(1.3-.65*wet);
		float blur=.0015+.005*(1.-wet);
		mirror=texture(mirror_image,mirror_uv).rgb*.44;
		mirror+=texture(mirror_image,mirror_uv+vec2(0.,blur)).rgb*.28;
		mirror+=texture(mirror_image,mirror_uv-vec2(0.,blur)).rgb*.28;
		float fresnel=pow(1.-max(.0,ray.y),2.);
		film=mirror_strength*(.14+.49*fresnel)*(.08+.88*wet)*(1.-seam);
	}
	ALBEDO*=1.-film;
	EMISSION=(1.-daylight)*glow*.48*(wet*.81+.045)*(.82+.28*grit)+film*mirror;
}

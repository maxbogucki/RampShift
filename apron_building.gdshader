shader_type spatial;
uniform vec3 color:source_color;
uniform float day;
uniform float offices;
varying vec3 local;
varying vec3 face;
varying vec3 pos;
void vertex(){
	local=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=NORMAL;
}
float rand(vec2 x){
	vec3 a=fract(vec3(x.xyx)*vec3(.1031,.103,.0973));
	a+=dot(a,a.yxz+33.33);
	return fract((a.x+a.y)*a.z);
}
void fragment(){
	vec2 uv=vec2(abs(face.x)>.5?local.z:local.x,pos.y);
	float sheet=uv.x*3.6;
	float wave=sin(sheet*6.28318);
	float aa=1.-smoothstep(.16,.49,fwidth(sheet));
	float rib=wave*aa;
	vec2 storey=vec2(uv.x/2.54,uv.y/3.35);
	vec2 f=fract(storey);
	vec2 id=floor(storey)+floor(pos.xz*.012)*72.;
	float panel=rand(floor(uv*vec2(.87,.23)));
	float seam=step(.975,fract(uv.y/3.35));
	float runoff=rand(vec2(floor(uv.x*19.),floor(uv.y*.081)));
	float base=1.-.34*exp(-abs(uv.y)*1.4);
	ALBEDO=color*(.87+.052*rib+.15*panel+.08*runoff-.38*seam)*base;
	ROUGHNESS=.58-.12*rib;
	METALLIC=.24;
	if(abs(face.y)<.5){
		float window=step(.084,f.x)*step(f.x,.916)*step(.29,f.y)*step(f.y,.68)*step(.02,abs(f.x-.5))*offices;
		float lit=step(.66,rand(id));
		vec3 glass=mix(vec3(.17,.29,.34),vec3(.09,.12,.17),f.y);
		vec3 lamp=mix(vec3(.81,.59,.34),vec3(.42,.67,.81),rand(id+6.));
		ALBEDO=mix(ALBEDO,glass,window);
		EMISSION=lamp*window*lit*(.38+.3*rand(id+42.))*(1.-day*.89);
		ROUGHNESS=mix(ROUGHNESS,.23,window);
	}
}

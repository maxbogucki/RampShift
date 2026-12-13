shader_type spatial;
// Cases under the cargo net. The deck footprint and mass remain independent
// of the finish, so a different freight type never changes a handoff height.
uniform vec3 fabric:source_color;
uniform float variation=0.;
uniform int kind=0;
varying vec3 point;
varying vec3 face;
void vertex(){
	point=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	face=NORMAL;
}
float hash(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float line(float x,float thickness){
	float aa=max(.001,fwidth(x));
	return (1.-smoothstep(thickness,thickness+aa,abs(fract(x+.5)-.5)))*min(1.,2.*thickness/aa);
}
void fragment(){
	vec2 uv=abs(face.y)>.5?point.xz:vec2(point.x+point.z,point.y);
	uv+=vec2(variation*.28,.0);
	vec2 tile=uv*vec2(1.85,2.82);
	float fleck=hash(floor(uv*270.));
	if(kind==1){
		// Groove, gasket, recessed grip and central latch on each transit case.
		tile=uv*vec2(1.38,1.83);
		vec2 local=abs(fract(tile)-.5);
		float frame=max(line(tile.x,.028),line(tile.y,.041));
		float seal=max(line(tile.x,.006),line(tile.y,.009));
		float ribs=line(tile.x*8.,.09)*step(local.y,.34);
		float grip=step(local.x,.134)*step(local.y,.077);
		float latch=step(abs(local.x-.32),.042)*step(abs(local.y-.43),.069);
		vec3 shell=fabric*(.71+.32*ribs+.12*fleck);
		shell=mix(shell,vec3(.48,.54,.59),frame);
		ALBEDO=mix(shell*(1.-.88*max(grip,seal)),vec3(.67,.68,.65),latch);
		METALLIC=.39+.44*frame;
		ROUGHNESS=.38-.12*frame;
	}else if(kind==2){
		// Tensioned insulated wrap with pressed seams and specular folds.
		float seam=line(uv.x*1.43,.013);
		float k=uv.x*61.+3.*sin(uv.y*3.9+uv.x*11.)+variation;
		float fold=.5+.5*sin(k+.67*sin(uv.x*94.));
		float foil=.68+.16*fold+.075*fleck+.08*sin(uv.y*44.+fold);
		ALBEDO=fabric*foil*(1.-.56*seam);
		ROUGHNESS=.32+.18*fold;
		METALLIC=.46;
	}else{
		float joint=max(line(tile.x,.004),line(tile.y,.007));
		float tape=line(tile.x+.5,.041);
		vec2 f=fract(tile);
		float tag=step(.07,f.x)*step(f.x,.36)*step(.64,f.y)*step(f.y,.86);
		float barcode=line(f.x*44.,.2)*step(.71,f.y);
		float crease=.42*sin(uv.x*39.)+.28*sin(uv.x*8.)+.19*sin(uv.x*15.);
		float wrap=sin(uv.y*118.+crease*4.+sin(uv.x*9.));
		vec3 cardboard=fabric*(.8+.23*hash(floor(tile))-.59*joint+.13*tape+.08*fleck+.03*wrap);
		ALBEDO=mix(cardboard,vec3(.78-.69*barcode),tag*.83);
		ROUGHNESS=.54+.065*wrap+.06*crease-.16*tape;
		METALLIC=.045;
	}
}

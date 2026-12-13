shader_type spatial;
uniform float daylight;
void fragment(){
	float glass=step(.001,UV.x);
	float reflection=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 pane=mix(vec3(.022,.060,.102),vec3(.14,.27,.35),UV.y);
	ALBEDO=mix(COLOR.rgb,pane+reflection*.22,glass);
	ROUGHNESS=mix(.66,.18,glass);
	METALLIC=mix(.18,.42,glass);
	vec3 lamp=mix(vec3(.63,.44,.22),vec3(.21,.48,.63),step(.33,UV.x));
	EMISSION=lamp*UV.x*(1.-.97*daylight)*(.56+.85*UV.y);
}

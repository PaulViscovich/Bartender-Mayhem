shader_type spatial;
render_mode cull_back;
uniform vec4 base_color : source_color = vec4(0.06, 0.075, 0.095, 1.0);
uniform float sheen = 0.31;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec3 v){return fract(sin(dot(v,vec3(12.9898,78.233,45.164)))*43758.5453);}
void fragment(){
	vec3 p=world_pos;
	float a=sin(p.x*7.0+p.z*13.0+sin(p.z*2.8)*1.4+sin(p.x*3.0)*0.6);
	float b=sin(p.z*19.0+p.x*4.7+sin(p.x*3.2)*2.0);
	float vein=pow(1.0-abs(a*b),15.0);
	float speck=hash(floor(p*96.0))*0.025;
	ALBEDO=base_color.rgb+vec3(vein*0.033+speck*0.45);
	ROUGHNESS=sheen;
	METALLIC=0.06;
	SPECULAR=0.6;
}

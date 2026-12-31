shader_type spatial;
uniform vec4 base_color:source_color=vec4(0.28,0.14,0.07,1.0);
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
	vec3 p=wp;
	float grain=sin(p.x*33.0+sin(p.y*3.1+p.z)*0.8+sin(p.x*11.0)*0.5);
	float fine=sin(p.x*147.0+p.y*2.0+sin(p.y*9.0)*0.2);
	float band=sin(p.x*9.0+sin(p.y*0.8)*0.6);
	ALBEDO=base_color.rgb*(0.84+grain*0.09+fine*0.025+band*0.10);
	ROUGHNESS=0.46;
	SPECULAR=0.45;
}

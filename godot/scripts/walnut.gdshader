shader_type spatial;
uniform vec4 base_color:source_color=vec4(0.28,0.14,0.07,1.0);
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 p=vec2(wp.x+wp.z*.17,wp.y);
 float warp=noise2(p*vec2(5.0,1.3));
 float grain=noise2(vec2(p.x*76.0+warp*3.0,p.y*2.0));
 float fine=noise2(p*vec2(215.0,23.0));
 float plank=noise2(p*vec2(8.5,.65));
 ALBEDO=base_color.rgb*(.75+grain*.24+fine*.07+plank*.21);
 ROUGHNESS=.48+fine*.08;SPECULAR=.41;
}

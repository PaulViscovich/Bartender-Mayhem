shader_type spatial;
uniform vec4 floor_color:source_color=vec4(.18,.11,.07,1.);
uniform float tile_width=1.0;
uniform float tile_depth=1.0;
uniform float checker=0.0;
uniform float stone=0.0;
uniform float readability=0.0;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
void fragment(){
 vec2 p=wp.xz/vec2(tile_width,tile_depth);
 p.x+=mod(floor(p.y),2.0)*.5*(1.0-checker);
 vec2 cell=floor(p);
 vec2 local=fract(p);
 float seam=smoothstep(.004,.022,min(min(local.x,1.-local.x),min(local.y,1.-local.y)));
 float grain=sin(wp.x*4.+sin(wp.z*4.)+wp.z*55.)*.023;
 vec3 c=floor_color.rgb*(.88+.13*hash(cell)+grain*(1.-stone));
 c=mix(c,mix(vec3(.67,.70,.69),vec3(.042,.055,.063),mod(cell.x+cell.y,2.0)),checker);
 // Quiet the busy floor behind the patrons on phone screens. Preserve
 // planks, tiles and checker pattern, but reduce their visual noise.
 float luminance=dot(c,vec3(.2126,.7152,.0722));
 c=mix(c,vec3(luminance),readability*.32);
 c=mix(c,vec3(.24,.26,.28),checker*readability*.36);
 ALBEDO=c*mix(mix(.54,1.,seam),mix(.79,1.,seam),readability);
 ROUGHNESS=mix(.68,.79,stone);SPECULAR=.35;
}

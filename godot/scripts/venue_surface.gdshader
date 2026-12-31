shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 cover_scale=vec2(1.0);
uniform vec2 cover_offset=vec2(0.0);
void fragment(){
	vec3 color=texture(art,UV*cover_scale+cover_offset).rgb;
	ALBEDO=color*.94;
}

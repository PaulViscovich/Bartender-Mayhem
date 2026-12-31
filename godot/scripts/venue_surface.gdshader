shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic;
uniform vec2 cover_scale=vec2(1.0);
uniform vec2 cover_offset=vec2(0.0);
uniform vec4 upper_wall:source_color=vec4(.08,.06,.05,1.0);
void fragment(){
	vec2 uv=UV*cover_scale+cover_offset;
	// A modular backbar rather than one stretched photograph. Mirroring
	// preserves the woodwork/pilaster edge at each architectural joint.
	float mirrored_x=1.0-abs(mod(uv.x,2.0)-1.0);
	vec3 color=texture(art,vec2(mirrored_x,clamp(uv.y,0.001,.999))).rgb;
	float wall_blend=smoothstep(-.095,.025,uv.y);
	ALBEDO=mix(upper_wall.rgb,color*.94,wall_blend);
}

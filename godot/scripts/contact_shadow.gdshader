shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
	vec2 p=(UV-.5)*2.0;
	ALBEDO=vec3(.025,.022,.022);
	ALPHA=(1.0-smoothstep(.16,1.0,length(p)))*.38;
}

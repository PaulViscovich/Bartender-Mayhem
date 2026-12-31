shader_type spatial;
render_mode unshaded,cull_disabled;

// Three alpha-cut layers of the original high-resolution patron art. Each layer
// shares the same textured mesh; the arms articulate separately from the trunk.
uniform sampler2D artwork : source_color,filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color=vec4(1.0);
uniform vec2 figure_size=vec2(.8,2.4);
uniform vec4 joints=vec4(.20,.39,.55,.51); // shoulder, elbow, wrist, hip
uniform int part=0; // -1: left arm, 0: torso/head/legs, +1: right arm
uniform vec3 arm_pose=vec3(0.0); // upper rotation, elbow bend, depth swing
uniform float phase=0.0;
uniform float walk=0.0;
uniform float sway=0.0;
uniform float breath=0.0;
uniform float head_tilt=0.0;
uniform float head_nod=0.0;

vec2 art_point(vec2 uv){
	return vec2((uv.x-.5)*figure_size.x,(1.0-uv.y)*figure_size.y);
}
vec2 rotate2(vec2 p,float a){
	float s=sin(a),c=cos(a);
	return vec2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float arm_inside(vec2 uv,float side,float margin){
	float edge=(side<0.0)?uv.x:(1.0-uv.x);
	// The shoulder joins the torso diagonally, then follows the sleeve.
	float inner=mix(.205,.285,smoothstep(joints.x-.035,joints.x+.075,uv.y));
	inner=mix(inner,.242,smoothstep(joints.y-.02,joints.z+.01,uv.y));
	return step(edge,inner+margin)*step(joints.x-.028-margin,uv.y)*step(uv.y,joints.z+.033+margin);
}
void vertex(){
	vec2 p=art_point(UV);
	float z=0.0;
	if(part==0){
		// Alternating planted and lifted feet, with gradual weighting at the hip.
		float side=mix(-1.0,1.0,smoothstep(.465,.535,UV.x));
		float leg=pow(clamp((UV.y-joints.w)/(1.0-joints.w),0.0,1.0),1.18);
		float stride=sin(phase)*side;
		p.x+=side*.027*leg*walk*abs(stride);
		p.y+=.13*max(0.0,stride)*leg*walk;
		z+=.35*stride*leg*walk;
		float head_mask=1.0-smoothstep(joints.x-.07,joints.x+.015,UV.y);
		vec2 neck=art_point(vec2(.5,joints.x+.005));
		p=mix(p,neck+rotate2(p-neck,head_tilt),head_mask);
		z+=head_nod*head_mask;
	}else{
		float side=float(part);
		vec2 shoulder=art_point(vec2(.5+side*.31,joints.x));
		vec2 elbow=art_point(vec2(.5+side*.385,joints.y));
		float bend=smoothstep(joints.y-.024,joints.y+.036,UV.y);
		p=elbow+rotate2(p-elbow,arm_pose.y*bend);
		p=shoulder+rotate2(p-shoulder,arm_pose.x);
		float y=p.y-shoulder.y;
		p.y=shoulder.y+y*cos(arm_pose.z);
		z=-y*sin(arm_pose.z)+.036;
	}
	// Chest breathing and weight shifts are shared by all layers, so shoulders
	// stay attached to the body. Feet remain anchored except during a step.
	float weight=smoothstep(.04,.73,p.y/figure_size.y);
	p.x+=sway*weight;
	p.y+=breath*weight;
	VERTEX=vec3(p.x,p.y,z);
}
void fragment(){
	float left=arm_inside(UV,-1.0,0.0);
	float right=arm_inside(UV,1.0,0.0);
	if(part==0){
		// Keep a narrow sleeve overlap at the shoulder to close the seam.
		if(arm_inside(UV,-1.0,-.012)>.5 || arm_inside(UV,1.0,-.012)>.5){discard;}
	}else if(part<0){
		if(left<.5){discard;}
	}else if(right<.5){discard;}
	vec4 tex=texture(artwork,UV);
	if(tex.a<.46){discard;}
	ALBEDO=tex.rgb*tint.rgb;
}

shader_type spatial;
render_mode cull_back;

// Seamless 3D volumetric skinned PBR character shader for Last Call: Bartender Mayhem.
// Compatible with Godot 4.8 GL Compatibility renderer on both WebGL and Android.
// Front hemisphere renders the high-resolution venue-matched artwork under real 3D
// venue lighting & shadows; sides and back wrap crown hair/hat and garment fabric
// smoothly using vertex COLOR metadata (x=front/back, y=head mask, z=limb mask) so
// skeletal rotations never flip front/back textures.

uniform sampler2D artwork : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 rim_color : source_color = vec3(0.95, 0.80, 0.55);
uniform vec3 hair_color : source_color = vec3(0.18, 0.14, 0.12);
uniform vec3 garment_color : source_color = vec3(0.24, 0.20, 0.17);
uniform vec2 crown_uv = vec2(0.50, 0.045);
uniform float roughness_val = 0.68;
uniform float metallic_val = 0.05;
uniform float playfield_readability = 0.0;

varying vec3 v_meta;
varying vec2 v_uv;

void vertex() {
	v_meta = COLOR.rgb;
	v_uv = UV;
}

vec3 sample_clean_rgb(vec2 uv) {
	vec4 c = texture(artwork, uv);
	if (c.a >= 0.88) {
		return c.rgb;
	}
	vec2 texel = 1.0 / max(vec2(textureSize(artwork, 0)), vec2(64.0));
	vec3 accum = c.rgb * c.a;
	float w_sum = c.a;
	for (int ring = 1; ring <= 3; ring++) {
		float rad = float(ring) * 3.5;
		float rw = 1.0 / float(ring);
		for (int i = 0; i < 8; i++) {
			float ang = float(i) * 0.78539816;
			vec2 dir = vec2(cos(ang), sin(ang));
			vec4 s = texture(artwork, clamp(uv + dir * texel * rad, vec2(0.002), vec2(0.998)));
			float w = smoothstep(0.55, 0.92, s.a) * rw;
			accum += s.rgb * w;
			w_sum += w;
		}
	}
	return (w_sum > 0.01) ? (accum / w_sum) : garment_color;
}

void fragment() {
	vec3 col = sample_clean_rgb(v_uv);

	// Smooth transition from front studio projection (1.0) across rounded rim to rear wrap (0.0).
	float back_blend = (1.0 - smoothstep(0.22, 0.68, v_meta.x));
	float is_head = v_meta.y;
	float is_limb = v_meta.z;

	if (back_blend > 0.001) {
		vec2 sample_uv = clamp(
			crown_uv + vec2((v_uv.x - 0.5) * 0.16, (v_uv.y - 0.04) * 0.05),
			vec2(0.05),
			vec2(0.95)
		);
		vec3 crown_rgb = sample_clean_rgb(sample_uv);
		float strand = 0.92 + 0.08 * sin(v_uv.x * 160.0 + v_uv.y * 42.0);
		vec3 back_head = mix(hair_color, crown_rgb, 0.58) * strand * 0.90;

		float side_u = (v_uv.x < 0.5)
			? mix(0.28, 0.37, v_uv.x * 2.0)
			: mix(0.63, 0.72, (v_uv.x - 0.5) * 2.0);
		vec2 fabric_uv = clamp(vec2(side_u, clamp(v_uv.y, 0.24, 0.68)), vec2(0.05), vec2(0.95));
		vec3 fabric_rgb = sample_clean_rgb(fabric_uv);
		float seam = 1.0 - 0.12 * exp(-pow((v_uv.x - 0.5) / 0.045, 2.0));
		vec3 back_torso = mix(garment_color, fabric_rgb, 0.65) * seam * 0.88;

		vec3 back_limb = col * 0.86;
		vec3 back_target = mix(mix(back_torso, back_limb, is_limb), back_head, is_head);
		col = mix(col, back_target, back_blend);
	}

	vec3 base_col = col * tint.rgb;
	// Gentle neutral fill retains costume texture and skin tone while
	// pulling a dark silhouette out of the venue palette.
	ALBEDO = mix(base_col, sqrt(max(base_col,vec3(0.0))), playfield_readability * 0.22);
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val;
	SPECULAR = 0.35;

	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 3.3);
	EMISSION = rim_color * fresnel * 0.13
		+ vec3(0.70,0.84,1.0) * fresnel * playfield_readability * 0.25
		+ base_col * playfield_readability * 0.045;
}


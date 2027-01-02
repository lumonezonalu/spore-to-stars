shader_type canvas_item;

// Lightweight GL Compatibility underwater water-surface refraction & caustic light mesh shader.
// Style A: Crystal-clear sunlit turquoise tidepool with soft golden-white shallow highlights & cool aqua depth.

uniform float time_scale : hint_range(0.1, 3.0) = 0.52;
uniform float wave_density : hint_range(2.0, 24.0) = 9.2;
uniform float caustic_intensity : hint_range(0.0, 0.8) = 0.24;
uniform vec2 world_offset = vec2(0.0, 0.0);
uniform vec4 shallow_tint : source_color = vec4(0.56, 0.99, 0.96, 1.0);
uniform vec4 deep_tint : source_color = vec4(0.10, 0.56, 0.72, 1.0);
uniform vec4 caustic_color : source_color = vec4(1.0, 0.99, 0.90, 1.0);
uniform vec4 cool_caustic_color : source_color = vec4(0.68, 0.98, 1.0, 1.0);

float caustic_layer(vec2 p, float t) {
	vec2 q = p;
	q.x += sin(p.y * 1.15 + t * 0.92) * 0.52;
	q.y += cos(p.x * 1.08 - t * 0.78) * 0.52;
	float w1 = sin(q.x * 1.55 + q.y * 0.85 + t * 0.95);
	float w2 = cos(q.x * 0.75 - q.y * 1.48 - t * 0.72);
	float w3 = sin((q.x - q.y) * 1.12 + t * 0.64);
	float net = (w1 + w2 + w3) * 0.3333;
	float ridge = 1.0 - abs(net);
	return pow(clamp(ridge, 0.0, 1.0), 2.8);
}

void fragment() {
	float t = TIME * time_scale;
	vec2 p = UV * wave_density + world_offset;

	// Two counter-rotated caustic interference webs for organic water refraction mesh
	vec2 p_rot = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80);
	float c1 = caustic_layer(p, t);
	float c2 = caustic_layer(p_rot * 1.24 + vec2(3.1, -2.4), -t * 0.76);
	float web = clamp(c1 * 0.56 + c2 * 0.54, 0.0, 1.0);

	// Soft shimmering sunlit sparkle highlights along caustic intersections
	float shimmer = pow(clamp(c1 * c2 * 2.2, 0.0, 1.0), 1.45) * (0.68 + 0.32 * sin(t * 2.2 + p.x * 0.9 + p.y * 0.7));

	// Vertical crystal-clear depth gradient: warm sunlit golden-white top fading into cool aqua below
	float depth_mix = clamp(UV.y, 0.0, 1.0);
	vec3 tint = mix(shallow_tint.rgb, deep_tint.rgb, depth_mix);
	vec3 net_col = mix(caustic_color.rgb, cool_caustic_color.rgb, smoothstep(0.08, 0.82, depth_mix));
	float depth_boost = mix(1.30, 0.66, depth_mix);

	vec3 final_rgb = mix(tint, net_col, clamp(web * 0.74 + shimmer * 0.92, 0.0, 1.0));
	float alpha = clamp((web * 0.68 + shimmer * 0.62) * caustic_intensity * depth_boost, 0.0, 0.38);
	COLOR = vec4(final_rgb, alpha);
}

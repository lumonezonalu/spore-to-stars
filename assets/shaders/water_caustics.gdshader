shader_type canvas_item;

// Lightweight GL Compatibility underwater water-surface refraction & caustic light mesh shader.
// Uses layered sinusoidal interference webs + subtle depth tint + shimmer (zero unsupported GLSL features).

uniform float time_scale : hint_range(0.1, 3.0) = 0.68;
uniform float wave_density : hint_range(2.0, 24.0) = 10.5;
uniform float caustic_intensity : hint_range(0.0, 0.8) = 0.22;
uniform vec2 world_offset = vec2(0.0, 0.0);
uniform vec4 shallow_tint : source_color = vec4(0.32, 0.94, 0.98, 1.0);
uniform vec4 deep_tint : source_color = vec4(0.05, 0.24, 0.46, 1.0);
uniform vec4 caustic_color : source_color = vec4(0.78, 0.99, 1.0, 1.0);

float caustic_layer(vec2 p, float t) {
	vec2 q = p;
	q.x += sin(p.y * 1.4 + t * 1.15) * 0.45;
	q.y += cos(p.x * 1.3 - t * 0.95) * 0.45;
	float w1 = sin(q.x * 1.7 + q.y * 0.9 + t * 1.1);
	float w2 = cos(q.x * 0.8 - q.y * 1.6 - t * 0.85);
	float w3 = sin((q.x - q.y) * 1.25 + t * 0.72);
	float net = (w1 + w2 + w3) * 0.3333;
	float ridge = 1.0 - abs(net);
	return pow(clamp(ridge, 0.0, 1.0), 3.4);
}

void fragment() {
	float t = TIME * time_scale;
	vec2 p = UV * wave_density + world_offset;

	// Two counter-rotated caustic interference webs for organic water refraction mesh
	vec2 p_rot = vec2(p.x * 0.82 - p.y * 0.57, p.x * 0.57 + p.y * 0.82);
	float c1 = caustic_layer(p, t);
	float c2 = caustic_layer(p_rot * 1.28 + vec2(3.1, -2.4), -t * 0.86);
	float web = clamp(c1 * 0.62 + c2 * 0.58, 0.0, 1.0);

	// Crisp shimmering specular highlights along caustic intersections
	float shimmer = pow(clamp(c1 * c2 * 2.4, 0.0, 1.0), 1.6) * (0.65 + 0.35 * sin(t * 2.6 + p.x + p.y));

	// Subtle vertical ocean depth tint (brighter turquoise near north/top, deeper indigo near south/bottom)
	float depth_mix = clamp(UV.y, 0.0, 1.0);
	vec3 tint = mix(shallow_tint.rgb, deep_tint.rgb, depth_mix);
	float depth_boost = mix(1.22, 0.58, depth_mix);

	vec3 final_rgb = mix(tint, caustic_color.rgb, clamp(web * 0.72 + shimmer * 0.85, 0.0, 1.0));
	float alpha = clamp((web * 0.75 + shimmer * 0.65) * caustic_intensity * depth_boost, 0.0, 0.42);
	COLOR = vec4(final_rgb, alpha);
}

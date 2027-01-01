shader_type canvas_item;

// Lightweight GL Compatibility 2D periodic diagonal gloss sweep for Supercell buttons & cards.
uniform float sweep_speed : hint_range(0.1, 3.0) = 0.72;
uniform float sweep_period : hint_range(1.2, 6.0) = 2.8;
uniform float sweep_width : hint_range(0.04, 0.45) = 0.16;
uniform float sweep_intensity : hint_range(0.0, 0.8) = 0.34;
uniform float sweep_angle : hint_range(-1.5, 1.5) = 0.55;
uniform vec4 sweep_color : source_color = vec4(1.0, 0.99, 0.92, 1.0);

void fragment() {
	vec4 base = COLOR;
	float diag = UV.x * cos(sweep_angle) + UV.y * sin(sweep_angle);
	float phase = mod(TIME * sweep_speed, sweep_period) - 0.55;
	float dist = abs(diag - phase);
	float primary_band = smoothstep(sweep_width, 0.0, dist);
	float secondary_band = smoothstep(sweep_width * 0.45, 0.0, abs(diag - (phase - sweep_width * 0.85))) * 0.45;
	float gloss = clamp(primary_band + secondary_band, 0.0, 1.0) * sweep_intensity;
	// Subtle top specular strip for glossy jelly feel
	float top_strip = smoothstep(0.28, 0.0, UV.y) * 0.10;
	float total_shine = clamp(gloss + top_strip, 0.0, 0.55);
	COLOR = vec4(mix(base.rgb, sweep_color.rgb, total_shine), base.a);
}

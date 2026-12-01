shader_type canvas_item;

// --- Uniforms (Adjustable in the Godot Inspector under Shader Parameters) ---
uniform vec2 move_direction = vec2(0.15, 0.03);
uniform float time_scale : hint_range(0.0, 2.0) = 0.5;
uniform vec4 fog_color : source_color = vec4(0.85, 0.88, 0.92, 1.0);
uniform float fog_density : hint_range(0.0, 1.0) = 0.6;
uniform float fog_scale : hint_range(1.0, 10.0) = 3.5;

// Pseudo-random number generator for noise grid corners
float random(vec2 st) {
	return fract(sin(dot(st.xy, vec2(12.9898, 78.233))) * 43758.5453123);
}

// 2D Value Noise with cubic interpolation
float noise(vec2 st) {
	vec2 i = floor(st);
	vec2 f = fract(st);
	
	float a = random(i);
	float b = random(i + vec2(1.0, 0.0));
	float c = random(i + vec2(0.0, 1.0));
	float d = random(i + vec2(1.0, 1.0));
	
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) + (c - a) * u.y * (1.0 - u.x) + (d - b) * u.x * u.y;
}

// Fractal Brownian Motion (FBM) - layers multiple octaves of noise for fluffy clouds
float fbm(vec2 st) {
	float value = 0.0;
	float amplitude = 0.5;
	for (int i = 0; i < 5; i++) {
		value += amplitude * noise(st);
		st *= 2.0;
		amplitude *= 0.5;
	}
	return value;
}

void fragment() {
	// Base movement time calculations
	float current_time = TIME * time_scale;
	
	// Create moving texture coordinates based on the direction and scale uniforms
	vec2 moving_uv = UV * fog_scale - (move_direction * current_time);
	
	// Domain Warping: Use noise to offset the noise lookup coordinates.
	// This shifts the cloud shapes organically so it looks like it is swirling/evolving, not just sliding.
	vec2 organic_distortion = vec2(
		fbm(moving_uv + vec2(current_time * 0.08, current_time * 0.03)),
		fbm(moving_uv - vec2(current_time * 0.04, current_time * 0.06))
	);
	
	// Sample final structural fog factor using our distorted coordinate map
	float fog_factor = fbm(moving_uv + organic_distortion * 1.3);
	
	// Soften up edges and control contrast profile
	fog_factor = smoothstep(0.2, 0.8, fog_factor);
	
	// Combine structural factor with overall density limits
	float final_alpha = fog_factor * fog_density;
	
	// Output directly over the original screen buffer elements below the ColorRect
	COLOR = vec4(fog_color.rgb, final_alpha);
}

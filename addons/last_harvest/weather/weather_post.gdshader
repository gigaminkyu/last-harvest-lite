shader_type canvas_item;
render_mode unshaded;
// Last Harvest — Weather Post FX (Godot 4.3, GL Compatibility / WebGL2 safe)
// Applied to a SubViewportContainer: samples the viewport TEXTURE, then grades it
// (tint / saturation / contrast / vapour heat-haze / drifting fog / vignette /
// frost / ash grain / lightning flash). `roofs[]` is a list of under-roof
// rectangles in UV space; grading is damped inside them so shelter feels dry.

uniform vec2 view_size = vec2(640.0, 360.0);
uniform vec4 tint = vec4(1.0, 1.0, 1.0, 1.0);
uniform float saturation = 1.0;
uniform float contrast = 1.0;
uniform float brightness = 1.0;
uniform vec4 grade_color = vec4(1.0, 0.9, 0.8, 1.0);
uniform float grade_amount = 0.0;
uniform float vignette = 0.0;
uniform vec4 vignette_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform float heat_haze = 0.0;
uniform float fog_density = 0.0;
uniform vec4 fog_color = vec4(0.9, 0.9, 0.85, 1.0);
uniform float frost = 0.0;
uniform float grain = 0.0;
uniform float flash = 0.0;
uniform float shelter_strength = 0.8;
uniform vec4 roofs[8];
uniform int roof_count = 0;
uniform float time_offset = 0.0;

float lh_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float lh_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = lh_hash(i);
	float b = lh_hash(i + vec2(1.0, 0.0));
	float c = lh_hash(i + vec2(0.0, 1.0));
	float d = lh_hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 px = UV * view_size;
	float t = TIME + time_offset;

	// --- heat haze: wobbly air, strongest near the hot ground -------------
	if (heat_haze > 0.001) {
		float band = smoothstep(0.30, 1.0, uv.y) * 0.75 + smoothstep(0.28, 0.5, uv.y) * (1.0 - smoothstep(0.5, 0.78, uv.y)) * 0.5;
		float wob = sin(uv.y * 86.0 + t * 3.1) * 0.0011
			+ sin(uv.y * 37.0 - t * 4.3) * 0.0006
			+ sin(uv.y * 13.0 + uv.x * 3.0 + t * 2.2) * 0.0009;
		uv.x += wob * heat_haze * band;
		uv.y += cos(uv.x * 42.0 + t * 2.7) * 0.00045 * heat_haze * band;
	}

	vec3 col = texture(TEXTURE, uv).rgb;

	// --- shelter mask: pixels under a roof resist the weather grade --------
	float shelter = 0.0;
	for (int i = 0; i < 8; i++) {
		if (i >= roof_count) { break; }
		vec4 r = roofs[i];
		vec2 a = smoothstep(r.xy - vec2(0.008), r.xy + vec2(0.002), UV);
		vec2 b = 1.0 - smoothstep(r.zw - vec2(0.002), r.zw + vec2(0.008), UV);
		shelter = max(shelter, a.x * a.y * b.x * b.y);
	}
	float g = 1.0 - shelter * shelter_strength;

	// --- colour grade ------------------------------------------------------
	col *= mix(vec3(1.0), tint.rgb, g);
	col = (col - 0.5) * mix(1.0, contrast, g) + 0.5;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(lum), col, mix(1.0, saturation, g));
	col = mix(col, grade_color.rgb, grade_amount * g);
	col *= mix(1.0, brightness, g);

	// --- drifting fog banks ------------------------------------------------
	if (fog_density > 0.001) {
		float n1 = lh_noise(vec2(px.x * 0.012 + t * 0.11, px.y * 0.028));
		float n2 = lh_noise(vec2(px.x * 0.031 - t * 0.08, px.y * 0.05));
		float n = n1 * 0.6 + n2 * 0.4;
		float bank = fog_density * (0.42 + 0.58 * n) * g;
		bank *= mix(0.55, 1.0, smoothstep(0.0, 0.45, UV.y));
		col = mix(col, fog_color.rgb, clamp(bank, 0.0, 0.92));
	}

	// --- vignette ----------------------------------------------------------
	vec2 vc = (UV - 0.5) * vec2(view_size.x / view_size.y, 1.0);
	float d = length(vc) / 0.92;
	float vig = smoothstep(0.42, 1.03, d) * vignette;
	col = mix(col, col * vignette_color.rgb, vig * 0.78);

	// --- frost creeping in from the corners ---------------------------------
	if (frost > 0.001) {
		float edge = smoothstep(0.32, 0.95, d);
		float pattern = lh_noise(px * 0.085) * 0.5 + lh_noise(px * 0.21) * 0.5;
		float f = edge * frost * (0.32 + 0.68 * smoothstep(0.42, 0.72, pattern));
		col = mix(col, vec3(0.86, 0.94, 1.0), clamp(f * 0.85, 0.0, 0.85));
		float sp = step(0.985, lh_hash(floor(px * 0.7) + floor(t * 2.0))) * edge * frost;
		col += vec3(sp * 0.3);
	}

	// --- grain / ash flecks ---------------------------------------------------
	if (grain > 0.025) {
		float n = lh_hash(floor(px) + floor(t * 12.0) * 17.0);
		float n2 = lh_noise(px * 0.35 + vec2(t * 3.0, t * 1.5));
		col += vec3((n * 0.5 + n2 * 0.5 - 0.5) * grain * g);
		col = max(col, vec3(0.0));
	}

	// --- lightning flash -----------------------------------------------------
	col += flash * vec3(0.78, 0.85, 1.0) * (0.55 + 0.45 * smoothstep(0.0, 0.1, UV.y));

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}

shader_type canvas_item;
// THE GRADE over the whole picture (under the HUD): the colour has drained out
// of the world. Cold ink in the shadows, a breath of warmth in the lights,
// film grain, the corners sinking away. What glows (the golden deflect flash,
// the red of an unblockable blow) keeps ALL its colour: it must be read at once.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;   // (no mipmaps: they cost a full-screen rebuild every frame)
uniform vec4 tint : source_color = vec4(1.0, 0.98, 0.96, 1.0);
uniform float saturation = 0.5;
uniform float contrast = 1.1;
uniform float lift = 1.12;           // brightness before the curve
uniform vec4 shadow_tone : source_color = vec4(0.95, 0.985, 1.06, 1.0);
uniform vec4 light_tone : source_color = vec4(1.06, 1.0, 0.92, 1.0);
uniform float vignette = 0.52;
uniform float grain = 0.032;
uniform float impact = 0.0;         // a big blow: colors split, the picture flares (0..1)
uniform float hurt = 0.0;           // YOU were hit: red bleeds into the edges (0..1)

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	// IMPACT: the picture punches inward a hair, and red, green and blue are
	// pulled apart toward the edges.
	vec2 from_center = SCREEN_UV - 0.5;
	vec3 c;
	if (impact > 0.001) {
		vec2 uv = 0.5 + from_center * (1.0 - 0.025 * impact);
		vec2 split = from_center * 0.018 * impact;
		c = vec3(texture(screen_tex, uv + split).r, texture(screen_tex, uv).g, texture(screen_tex, uv - split).b);
		c += impact * 0.1;
	} else {
		c = texture(screen_tex, SCREEN_UV).rgb;
	}
	float top = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	float vivid = (top - low) * smoothstep(0.42, 0.72, top);     // bright AND colourful: a signal
	float keep = smoothstep(0.16, 0.42, vivid);
	vec3 raw = c;
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	// Old blood and embers are the last colours left in the world: they stay.
	float rust = smoothstep(0.28, 0.5, (c.r - max(c.g, c.b)) / max(c.r, 0.05)) * smoothstep(0.05, 0.14, c.r);
	c = mix(vec3(grey), c, mix(saturation, 1.2, rust)) * lift;
	vec3 s = clamp(c, 0.0, 1.0);
	c = mix(c, s * s * (3.0 - 2.0 * s), (contrast - 1.0) * 2.4);
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c *= mix(shadow_tone.rgb, light_tone.rgb, smoothstep(0.06, 0.5, luma));
	c *= tint.rgb;
	c = mix(c, raw, keep);
	vec2 d = from_center * vec2(1.0, 0.88);
	float v = smoothstep(0.78, 0.26, length(d) * 1.25);
	c *= mix(1.0 - vignette, 1.0, v);
	c = mix(c, vec3(0.6, 0.02, 0.02), hurt * (1.0 - v) * (1.0 - v) * 0.55);
	// Grain: strongest in the half-tones, changes every frame.
	float n = hash(FRAGCOORD.xy + fract(TIME * 7.13) * vec2(311.0, 197.0)) - 0.5;
	c += n * grain * (0.5 + smoothstep(0.0, 0.25, luma) * 0.8);
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

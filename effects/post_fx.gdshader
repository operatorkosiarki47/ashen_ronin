shader_type canvas_item;
// THE DARK FANTASY LOOK, applied over the whole picture (but under the HUD):
//   - colors pulled toward a muted, gloomy palette (less saturated)
//   - more contrast, a color tint per arena
//   - a heavy VIGNETTE: the edges of the screen fall into darkness
//   - a little moving film GRAIN, like an old engraving come to life

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;   // (no mipmaps: they cost a full-screen rebuild every frame)
uniform vec4 tint : source_color = vec4(1.0, 0.92, 0.85, 1.0);
uniform float saturation = 0.72;     // 1 = normal colors, 0 = black and white
uniform float contrast = 1.12;
uniform float vignette = 0.7;        // how dark the corners get
uniform float vignette_size = 0.7;   // how far in the darkness creeps
uniform float grain = 0.045;
uniform float impact = 0.0;         // a big blow: colors split, the picture flares (0..1)
uniform float hurt = 0.0;           // YOU were hit: red bleeds into the edges (0..1)

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// IMPACT: the picture punches inward a hair, and red, green and blue
	// are pulled apart toward the edges (chromatic aberration).
	vec2 from_center = SCREEN_UV - 0.5;
	vec2 uv = 0.5 + from_center * (1.0 - 0.025 * impact);
	vec2 split = from_center * 0.018 * impact;
	vec3 c;
	if (impact > 0.001) {   // (one read of the screen when nothing is happening, three during a blow)
		c = vec3(texture(screen_tex, uv + split).r, texture(screen_tex, uv).g, texture(screen_tex, uv - split).b);
		c += impact * 0.12;
	} else {
		c = texture(screen_tex, SCREEN_UV).rgb;
	}
	float grey = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(grey), c, saturation);
	c = (c - 0.5) * contrast + 0.5;
	c *= tint.rgb;
	// Vignette: an oval of light in the middle, darkness at the edges.
	vec2 d = (SCREEN_UV - 0.5) * vec2(1.0, 0.85);
	float v = smoothstep(vignette_size, vignette_size * 0.35, length(d) * 1.4);
	c *= mix(1.0 - vignette, 1.0, v);
	c = mix(c, vec3(0.6, 0.02, 0.02), hurt * (1.0 - v) * (1.0 - v) * 0.55);
	// Grain: changes every frame.
	float n = hash(SCREEN_UV * 900.0 + fract(TIME * 13.7) * 100.0) - 0.5;
	c += n * grain;
	COLOR = vec4(clamp(c, 0.0, 1.0), 1.0);
}

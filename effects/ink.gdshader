shader_type canvas_item;
render_mode unshaded;
// THE INK LOOK for fighters (put on a CanvasGroup holding a whole figure):
//   - a dark ink OUTLINE around the silhouette, so he stands out from the floor
//   - a RIM of light on the edges that face the light (top and back),
//     tinted by the arena
//   - a touch of shade toward his feet, so he feels grounded
// The parts inside are already lit by the arena's lights; this only adds.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec4 outline_color : source_color = vec4(0.02, 0.015, 0.03, 0.95);
uniform float outline = 2.5;           // pixels on screen
uniform vec4 rim_color : source_color = vec4(0.9, 0.85, 0.75, 1.0);
uniform float rim = 0.85;
uniform vec4 halo_color : source_color = vec4(0.86, 0.3, 0.2, 0.85);   // the line AROUND the ink: who he is (GameFeel.ink)
uniform float halo = 1.6;              // its width
uniform float lift = 1.22;             // fighters are lit a little more than their world
uniform vec2 light_dir = vec2(-0.45, -0.9);   // where the light comes FROM (screen space)

float alpha_at(vec2 uv) {
	return textureLod(screen_tex, uv, 0.0).a;
}

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec4 c = texture(screen_tex, SCREEN_UV);
	if (c.a > 0.0001) {
		c.rgb /= c.a;   // the group buffer is premultiplied
	}
	// Outline: the most opaque neighbour within `outline` pixels. (Nothing to
	// look for inside him, nor where there is nobody near: most of the area.)
	float around = c.a;
	float beyond = c.a;
	if (c.a < 0.99) {
		for (int k = 0; k < 12; k++) {
			float a = float(k) * 0.523599;
			beyond = max(beyond, alpha_at(SCREEN_UV + vec2(cos(a), sin(a)) * px * (outline + halo)));
		}
		if (beyond > 0.004) {
			for (int k = 0; k < 8; k++) {
				float a = float(k) * 0.785398;
				around = max(around, alpha_at(SCREEN_UV + vec2(cos(a), sin(a)) * px * outline));
			}
		}
	}
	// Rim: inside the figure, but the pixels toward the light are empty.
	vec2 toward = normalize(light_dir) * px;
	float lit_edge = c.a * (1.0 - alpha_at(SCREEN_UV + toward * 5.0)) * 0.5;
	lit_edge = max(lit_edge, c.a * (1.0 - alpha_at(SCREEN_UV + toward * 2.5)));
	vec3 rgb = c.rgb + rim_color.rgb * lit_edge * rim * (0.3 + dot(c.rgb, vec3(0.5)));
	// Shade on the side away from the light.
	float dark_edge = c.a * (1.0 - alpha_at(SCREEN_UV - toward * 2.5));
	rgb *= 1.0 - dark_edge * 0.25;
	// Volume: lit from above, the figure darkens toward the feet.
	rgb *= mix(1.12, 0.9, smoothstep(0.15, 0.95, UV.y)) * lift;
	// Put the figure over its outline.
	float ink = clamp(around - c.a, 0.0, 1.0) * outline_color.a;
	vec3 out_rgb = mix(outline_color.rgb, rgb, c.a);
	float out_a = max(c.a, ink);
	float line = clamp(beyond - out_a, 0.0, 1.0) * halo_color.a;
	out_rgb = mix(halo_color.rgb, out_rgb, out_a / max(max(out_a, line), 0.001));
	COLOR = vec4(out_rgb, max(out_a, line));
}

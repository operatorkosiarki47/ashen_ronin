shader_type canvas_item;
render_mode unshaded;
// One depth of the dead city, its stone already worked out by menu_layer.gdshader
// (once): only what MOVES is left, the fog rising and the embers flickering.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 fog : source_color = vec4(0.25, 0.24, 0.235, 1.0);
uniform float fog_top = 0.4;
uniform float fog_low = 0.75;
uniform float fog_max = 0.95;
uniform float seed = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.004) {
		discard;
	}
	vec3 col = c.rgb / c.a;
	vec2 p = UV / TEXTURE_PIXEL_SIZE / 1080.0 + seed;
	float ember = smoothstep(0.1, 0.3, col.r - col.b);
	col *= 1.0 + ember * 0.2 * sin(TIME * 2.3 + p.x * 40.0) * sin(TIME * 5.1 + p.x * 90.0);
	if (UV.y > fog_top - 0.13) {
		float roll = texture(noise_tex, vec2(p.x * 0.5 + TIME * 0.004, p.y * 1.1 - TIME * 0.001)).r - 0.5;
		float f = smoothstep(fog_top, fog_low, UV.y + roll * 0.24) * fog_max;
		col = mix(col, fog.rgb * (0.8 + 0.5 * texture(noise_tex, vec2(p.x * 0.9 - TIME * 0.005, p.y * 2.0)).r), f);
	}
	COLOR = vec4(col, c.a);
}

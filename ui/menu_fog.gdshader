shader_type canvas_item;
// FOG lying between two depths of the city: slow, torn, never quite even.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 color : source_color = vec4(0.3, 0.29, 0.28, 1.0);
uniform float at = 0.7;        // its middle (0..1 down the screen)
uniform float thick = 0.12;
uniform float speed = 1.0;
uniform float amount = 0.8;
uniform vec2 sun = vec2(0.7, 0.3);
void fragment() {
	vec2 p = UV * vec2(1.778, 1.0);
	float t = TIME * speed;
	float w = texture(noise_tex, p * vec2(0.3, 0.8) + t * 0.002).r;
	float n = texture(noise_tex, p * vec2(0.45, 1.3) + vec2(t * 0.005, w * 0.3)).r * 0.65 + texture(noise_tex, p * vec2(1.3, 3.4) + vec2(t * 0.009, w)).r * 0.35;
	float band = exp(-pow((UV.y - at + (w - 0.5) * 0.08) / thick, 2.0));
	float close = exp(-abs(UV.x - sun.x) * 2.6);
	COLOR = vec4(color.rgb * (0.62 + 0.75 * close) * (0.7 + 0.6 * n), band * smoothstep(0.22, 0.75, n) * amount * COLOR.a);
}

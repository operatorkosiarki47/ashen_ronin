shader_type canvas_item;
render_mode unshaded, blend_add;
// The glow (effects/bloom.gd), laid over the picture.

uniform sampler2D near_tex : filter_linear, repeat_disable;
uniform sampler2D soft_tex : filter_linear, repeat_disable;
uniform sampler2D wide_tex : filter_linear, repeat_disable;
uniform float strength = 0.34;

void fragment() {
	vec3 c = texture(near_tex, UV).rgb * 0.2 + texture(soft_tex, UV).rgb * 0.75 + texture(wide_tex, UV).rgb * 0.7;
	COLOR = vec4(c * strength, 1.0);
}

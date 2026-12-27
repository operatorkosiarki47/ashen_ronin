shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Shrinks and blurs a picture (effects/bloom.gd); the first time it also keeps
// only what is bright.

uniform bool first = false;
uniform vec2 step_uv = vec2(0.003);     // one of OUR pixels

void fragment() {
	vec3 c = vec3(0.0);
	if (first) {
		vec2 d = step_uv * 0.27;
		c = texture(TEXTURE, UV + d).rgb + texture(TEXTURE, UV - d).rgb + texture(TEXTURE, UV + vec2(d.x, -d.y)).rgb + texture(TEXTURE, UV + vec2(-d.x, d.y)).rgb;
		c *= 0.25;
		float top = max(c.r, max(c.g, c.b));
		c *= smoothstep(0.66, 1.0, top);
	} else {
		c = texture(TEXTURE, UV).rgb * 0.2;
		for (int k = 0; k < 8; k++) {
			float a = float(k) * 0.7854;
			c += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * step_uv * (k % 2 == 0 ? 1.0 : 1.7)).rgb * 0.1;
		}
	}
	COLOR = vec4(c, 1.0);
}

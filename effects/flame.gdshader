shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// A DYING FIRE: a thin teardrop of light torn apart by noise that streams
// upward. A small pale heart, ember orange around it, mostly smoke.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 fire : source_color = vec4(0.91, 0.54, 0.24, 1.0);
uniform float seed = 0.0;
uniform float speed = 1.0;
uniform float wide = 0.55;       // how much of the picture the fire's foot fills
uniform float smoke = 0.5;

float grain(vec2 p) {
	return texture(grain_tex, p).r;
}

void fragment() {
	float y = 1.0 - UV.y;            // 0 at the foot, 1 at the top
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * speed;
	// The whole flame sways, and its tongues are dragged about more and more.
	float slow = grain(vec2(seed, t * 0.11)) - 0.5;
	float drag = grain(vec2(x * 0.16 + seed, y * 0.22 - t * 0.34)) - 0.5;
	float lick = grain(vec2(x * 0.34 + seed * 2.0, y * 0.4 - t * 0.62)) - 0.5;
	float bent = x + (slow * 0.9 + drag * 1.9) * y + lick * 0.7 * y;
	float high = 0.75 + 0.5 * slow;
	float body = wide * pow(max(1.0 - y / high, 0.0), 0.8) * smoothstep(-0.05, 0.16, y);
	float d = body - abs(bent) + lick * 0.6 * smoothstep(0.1, 0.6, y) - 0.12 * y;
	float edge = smoothstep(0.0, 0.1, d);
	float hot = clamp(d / wide * (1.45 - y), 0.0, 1.0);
	vec3 deep = vec3(0.35, 0.11, 0.05);
	vec3 col = mix(deep, fire.rgb * 0.85, smoothstep(0.02, 0.26, hot));
	col = mix(col, mix(fire.rgb, vec3(1.0, 0.86, 0.66), 0.65), smoothstep(0.3, 0.6, hot));
	col = mix(col, vec3(1.0, 0.94, 0.82), smoothstep(0.66, 0.95, hot));
	col *= mix(0.5, 1.0, smoothstep(0.0, 0.14, y));
	// Smoke curls off the tips and climbs.
	float wisp = grain(vec2(x * 0.2 + seed + slow * 0.3, y * 0.26 - t * 0.16));
	float s = smoothstep(0.46, 0.75, wisp) * smoothstep(0.3, 0.6, y) * smoothstep(1.0, 0.7, y) * smoothstep(0.8, 0.15, abs(bent)) * smoke;
	vec3 out_rgb = col * edge * 0.95 + vec3(0.09, 0.088, 0.092) * s * (1.0 - edge);
	COLOR = vec4(out_rgb, max(edge * 0.9, s * 0.55));
}

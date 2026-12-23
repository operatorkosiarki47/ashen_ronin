shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// COLD GHOST FIRE: a lost soul. A small black sun with a rim of pale light, and a long
// flame dragged out behind it (-x). COLOR (the modulate) tints it: whose it is.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform float seed = 0.0;
varying vec2 at;                          // from the orb's middle, in game units

void vertex() {
	at = VERTEX;
}

float grain(vec2 p) {
	return texture(grain_tex, p).r;
}

void fragment() {
	vec4 tint = COLOR;
	vec2 p = at;
	float t = TIME;
	float back = max(-p.x, 0.0) / 72.0;                // 0 at the heart, 1 at the tail's end
	float n = grain(vec2(p.x * 0.006 + t * 0.75 + seed, p.y * 0.011 + seed)) - 0.5;
	float m = grain(vec2(p.x * 0.013 + t * 1.35, p.y * 0.022 + seed * 3.0)) - 0.5;
	vec2 q = p + vec2(m * 5.0, (n * 38.0 + m * 14.0) * smoothstep(0.0, 0.5, back));
	float r = length(p + vec2(m, n) * 3.5);
	// The flame: thick around the heart, torn to a thread behind.
	float wide = p.x > 0.0 ? sqrt(max(1.0 - p.x * p.x / 290.0, 0.0)) * 15.0 : 15.0 * pow(max(1.0 - back, 0.0), 1.25);
	float fire = smoothstep(0.0, 7.0, wide - abs(q.y) + n * 9.0 * (0.3 + back)) * smoothstep(1.0, 0.75, back);
	float heart = smoothstep(11.5, 8.0, r);
	// Hollow: a small dead sun, black inside, a thin pale rim around it.
	float hollow = smoothstep(7.6, 5.4, r + n * 2.5 - p.x * 0.12);
	float glow = exp(-length(p) / 9.0) * 0.4 + exp(-abs(q.y) / 9.0) * 0.12 * (1.0 - back);
	glow *= smoothstep(30.0, 18.0, abs(p.y)) * smoothstep(-72.0, -40.0, p.x) * smoothstep(32.0, 18.0, p.x);
	vec3 deep = vec3(0.2, 0.25, 0.29);
	vec3 pale = vec3(0.66, 0.73, 0.77);
	vec3 col = mix(deep, pale * 0.75, fire * (1.0 - back) * 0.85);
	col = mix(col, vec3(0.82, 0.87, 0.88), heart);
	col = mix(col, vec3(0.03, 0.035, 0.045), hollow * heart);
	float a = max(fire * 0.8 * (1.0 - back * 0.6), heart);
	COLOR = vec4((col * a + pale * glow) * tint.rgb, a * 0.95) * tint.a;
}

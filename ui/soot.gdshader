shader_type canvas_item;
render_mode unshaded;
// A SMEAR OF SOOT: what the fight's text lies on. Ragged edges that crawl a
// little, thicker in the middle, with streaks where a hand dragged through it.

uniform vec2 px = vec2(300.0, 80.0);
uniform vec2 soft = vec2(40.0, 18.0);     // how far in from the edges it fades
uniform vec4 tint : source_color = vec4(0.03, 0.03, 0.04, 0.8);

float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) { return noise(p) * 0.55 + noise(p * 2.3 + 7.0) * 0.3 + noise(p * 5.1 + 3.0) * 0.15; }

void fragment() {
	vec2 p = UV * px;
	vec2 e = min(p, px - p) / soft;
	float d = min(min(e.x, e.y), 1.0) * min(1.0, 0.45 + 0.55 * min(e.x, e.y));
	float n = fbm(p / vec2(34.0, 15.0) + vec2(TIME * 0.05, TIME * -0.03));
	float streak = noise(vec2(p.x / 90.0, p.y / 2.6));
	float a = smoothstep(0.08, 0.95, d * 1.25 + (n - 0.5) * 0.95 * (1.0 - d * 0.6));
	a *= 0.88 + 0.12 * streak;
	COLOR = vec4(tint.rgb * (0.85 + 0.4 * n), tint.a * a) * vec4(1.0, 1.0, 1.0, COLOR.a);
}

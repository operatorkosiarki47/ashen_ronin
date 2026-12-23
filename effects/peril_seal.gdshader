shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Behind the 危 sign: a black diamond seal with a burning rim, red flames
// licking off it, and streaks rushing INTO it (something is coming).

uniform vec4 tint : source_color = vec4(1.0, 0.12, 0.08, 1.0);
uniform float age = 0.0;

float hash2(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 220.0;
	float pop = 1.0 - pow(1.0 - clamp(age / 0.14, 0.0, 1.0), 3.0);
	float fade = 1.0 - smoothstep(0.7, 1.0, age);
	p /= mix(1.9, 1.0, pop);
	float d = abs(p.x) + abs(p.y);               // a diamond
	float r = length(p);
	float a = atan(p.y, p.x);
	float inside = smoothstep(45.0, 43.0, d);
	float rim = smoothstep(4.0, 1.5, abs(d - 43.0));
	float rim2 = smoothstep(1.6, 0.6, abs(d - 35.0)) * 0.7;
	// Flames rise from the rim.
	float n = noise(vec2(p.x / 11.0, p.y / 17.0 + TIME * 5.0)) * 0.65 + noise(vec2(p.x / 5.0, p.y / 9.0 + TIME * 8.0)) * 0.35;
	float up = clamp(-p.y / 60.0 + 0.55, 0.0, 1.4);
	float flame = smoothstep(0.38, 0.75, n * up + exp(-max(d - 42.0, 0.0) / 13.0) * 0.55 - max(d - 42.0, 0.0) / 95.0) * step(42.0, d);
	// Streaks rushing inward.
	float slot = a / 6.2831853 * 26.0;
	float id = hash2(vec2(floor(slot), 3.0));
	float run = fract(id - TIME * 2.4);
	float streak = smoothstep(0.5, 0.0, abs(fract(slot) - 0.5) * 2.0) * smoothstep(0.14, 0.0, abs(r / 105.0 - (0.45 + 0.55 * run))) * step(0.45, id) * (1.0 - run * 0.6);
	float halo = exp(-r / 34.0) * 0.55;
	vec3 hot = mix(tint.rgb, vec3(1.0, 0.85, 0.6), 0.55);
	vec3 glow = tint.rgb * (halo * (1.0 - inside * 0.6) + flame * 0.95 + streak * 0.8) + hot * (rim * 1.1 + rim2) + hot * flame * flame * 0.35;
	float dark = max(inside * 0.88, smoothstep(75.0, 30.0, r) * 0.35);
	COLOR = vec4(glow * fade * pop, dark * fade * pop);
}

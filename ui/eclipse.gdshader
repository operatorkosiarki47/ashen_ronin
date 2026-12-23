shader_type canvas_item;
render_mode unshaded;
// THE BLACK SUN: a burnt-out disc, a hair of light around it, and a torn
// corona that hardly moves. The disc's radius is 1 / 2.2 of the half width.

uniform vec4 glow : source_color = vec4(0.47, 0.42, 0.35, 1.0);
uniform float strength = 1.0;
uniform vec2 px = vec2(100.0);

float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float cell(int i, int n, int z) {
	uint h = uint(((i % n) + n) % n) * 374761393u + uint(n) * 668265263u + uint(z + 1000) * 2246822519u;
	h = (h ^ (h >> 13u)) * 1274126177u;
	h ^= h >> 16u;
	return float(h & 65535u) / 65535.0;
}
// Noise around a circle, `n` lumps long, without a seam; z = its slow change.
float ring(float a, int n, float z) {
	float x = (a / TAU + 0.5) * float(n);
	int i = int(floor(x)); int k = int(floor(z));
	float u = smoothstep(0.0, 1.0, fract(x));
	return mix(mix(cell(i, n, k), cell(i + 1, n, k), u), mix(cell(i, n, k + 1), cell(i + 1, n, k + 1), u), smoothstep(0.0, 1.0, fract(z)));
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * 2.2;
	float r = length(p);
	float a = atan(p.y, p.x);
	float t = TIME;
	float aa = fwidth(r) * 1.2;
	float wob = ((ring(a, 23, 0.0) * 0.65 + ring(a, 61, 0.0) * 0.35) - 0.5) * 0.05;
	float disc = smoothstep(1.0 + wob + aa, 1.0 + wob - aa, r);
	// Corona: many thin rays, a few long ones.
	float rays = ring(a, 67, t * 0.25) * 0.6 + ring(a, 173, t * 0.4) * 0.4;
	float longr = pow(ring(a, 29, 3.0 + t * 0.1), 3.0);
	float reach = 0.16 + 0.35 * rays * rays + 1.0 * longr;
	float out_d = max(r - 1.0 - wob, 0.0);
	float corona = exp(-out_d / (reach * 0.42)) * (0.35 + 0.65 * rays);
	corona *= smoothstep(2.15, 1.5, r);
	float hair = exp(-abs(r - 1.0 - wob) * 26.0) * (0.45 + 0.75 * smoothstep(-0.4, 1.0, dot(normalize(p + 0.001), normalize(vec2(-0.6, -0.8)))));
	float light = (corona * 0.7 + hair) * strength * (0.93 + 0.07 * sin(t * 1.7));
	// The dead face: barely visible scars.
	float scars = smoothstep(0.62, 0.8, noise(p * 3.2 + 9.0)) * 0.05 + noise(p * 9.0) * 0.02;
	vec3 face = vec3(0.028, 0.027, 0.032) + scars * vec3(1.0, 0.95, 0.9) * smoothstep(1.0, 0.3, r);
	vec3 c = mix(glow.rgb * (0.75 + 0.6 * light), face, disc * (1.0 - clamp(hair, 0.0, 1.0)));
	float al = max(disc * 0.96, clamp(light, 0.0, 1.0) * (1.0 - disc) + hair * disc);
	COLOR = vec4(c, clamp(al, 0.0, 1.0) * COLOR.a);
}

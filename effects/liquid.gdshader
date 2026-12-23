shader_type canvas_item;
// LAVA AND WATER in the arenas' pits: slow, drifting, never repeating.

uniform vec4 deep : source_color = vec4(0.05, 0.09, 0.15, 1.0);
uniform vec4 bright : source_color = vec4(0.5, 0.68, 0.9, 1.0);
uniform bool lava = false;

varying vec2 world;

void vertex() {
	world = VERTEX;
}

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 p = world * vec2(1.0, 1.7);
	float t = TIME;
	vec2 drift = vec2(noise(p / 60.0 + t * 0.15), noise(p / 60.0 + 9.0 - t * 0.12)) - 0.5;
	float a = noise(p / 34.0 + drift * 2.4 + vec2(t * 0.1, 0.0));
	float b = noise(p / 13.0 - drift * 2.0 - vec2(t * 0.16, t * 0.05));
	vec3 c;
	if (lava) {
		// Dark crust, with fire in the seams between its plates.
		float seam = 1.0 - smoothstep(0.0, 0.2, abs(a - 0.5));
		float glow = seam * (0.65 + 0.35 * b) + smoothstep(0.62, 0.9, a) * 0.55;
		glow *= 0.88 + 0.12 * sin(t * 1.7 + a * 9.0);
		c = mix(deep.rgb, bright.rgb, clamp(glow, 0.0, 1.0));
		c += vec3(1.0, 0.75, 0.35) * pow(seam, 5.0) * 0.4;
	} else {
		// Dark water with thin lines of light sliding over it.
		float line = 1.0 - smoothstep(0.0, 0.05, abs(a * 0.7 + b * 0.3 - 0.5));
		c = mix(deep.rgb, bright.rgb, a * 0.16 + line * 0.3);
	}
	COLOR = vec4(c, 1.0);
}

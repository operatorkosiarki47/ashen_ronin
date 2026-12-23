shader_type canvas_item;
render_mode unshaded, blend_add;
// STEEL ON STEEL (GameFeel.clash): the blow comes along +x. A white-hot cut
// across it, a ring that snaps open and thins, and shards of light thrown
// up and down along the blade.

uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float age = 0.0;     // 0..1
uniform float seed = 0.0;

float hash(float n) { vec3 p = fract(vec3(n) * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float out_t = 1.0 - pow(1.0 - age, 3.0);
	float fade = 1.0 - age;
	// The ring, wider where the blade ran.
	float rr = mix(0.12, 0.86, out_t);
	float width = mix(0.05, 0.007, out_t) * (0.5 + abs(sin(a)));
	float ring = smoothstep(width, 0.0, abs(r - rr)) * fade;
	// The cut: a long thin flare across the blow.
	float cut = smoothstep(0.022 * fade + 0.0001, 0.0, abs(p.x + p.y * 0.06)) * smoothstep(0.98, 0.1, abs(p.y)) * fade;
	// Needles: 72 rays, each with its own length and speed.
	float slot = a / 6.2831853 * 72.0;
	float id = floor(slot) + seed;
	float mid = abs(fract(slot) - 0.5) * 2.0 * (0.6 + r * 2.2);   // (thin all the way out)
	float reach = out_t * (0.35 + 0.65 * hash(id)) * (0.45 + 0.55 * abs(sin(a)));
	float shard = smoothstep(0.55, 0.0, mid) * smoothstep(reach, reach - 0.06, r) * smoothstep(reach - 0.34, reach, r) * step(0.5, hash(id + 7.0)) * fade;
	float core = exp(-r * r * (190.0 + 300.0 * age)) * fade * fade;
	float hot = clamp(core * 1.4 + cut * 0.9 + shard * 0.5 + ring * 0.35, 0.0, 1.0);
	float light = core * 0.7 + cut * 0.75 + shard * 0.85 + ring * 0.42;
	COLOR = vec4(mix(tint.rgb, vec3(1.0), hot) * light, 1.0);
}

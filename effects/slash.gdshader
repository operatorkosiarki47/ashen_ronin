shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// WHERE A BLOW HITS (combat/hitbox.gd) and the wave of a slam
// (GameFeel.shockwave): a smear of ash dragged through the air by cold steel.
// It never lies: the bright front is where the hit area ends.
// One material for everybody. What to draw comes with the corners:
//   UV.x = kind * 10 + u,  UV.y = seed * 10 + v,  COLOR = tint, alpha = how fresh
//   kind 0 = swing   (u along the arc, v from the hand out to the reach)
//        1 = floor   (u, v across a square; the ring is the hit area)
//        2 = thrust  (u along the stab, v across it)
//        3 = wave    (like 1, only the running ring of dust)
//        4 = plain

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D crack_tex : repeat_enable, filter_linear_mipmap;

const float SQUARE = 1.12;    // how much larger than the ring its square is

float grain(vec2 p) {
	return smoothstep(0.25, 0.75, texture(grain_tex, p).r);
}

void fragment() {
	float kind = floor(UV.x / 10.0 + 0.02);
	float seed = floor(UV.y / 10.0 + 0.02);
	float u = UV.x - kind * 10.0;
	float v = UV.y - seed * 10.0;
	float fresh = COLOR.a;
	float gone = 1.0 - fresh;
	vec3 tint = COLOR.rgb;
	// Red (cannot be blocked) stays red; every other colour is only a breath in the ash.
	float peril = smoothstep(1.6, 2.6, tint.r / max(max(tint.g, tint.b), 0.01));
	vec3 ash = mix(mix(vec3(0.56, 0.55, 0.54), tint, 0.3), tint * vec3(0.8, 0.75, 0.75), peril);
	vec3 steel = mix(mix(vec3(0.86, 0.9, 0.95), tint, 0.3), tint, peril);
	float body = 0.0;     // smeared ash
	float rim = 0.0;      // cold light
	float s = seed * 0.137;
	if (kind < 0.5) {
		float hair = grain(vec2(u * 0.16 + s, v * 1.5 + s));
		float hair2 = grain(vec2(u * 0.3 - s, v * 4.2 + s * 3.0));
		float ends = smoothstep(0.0, 0.2, u) * smoothstep(1.0, 0.8, u);
		float strands = hair * 0.6 + hair2 * 0.55;
		body = smoothstep(0.42, 1.0, v) * smoothstep(0.3 + gone * 0.7, 0.75 + gone * 0.5, strands + v * 0.25 - (1.0 - ends) * 0.3) * 0.62;
		body = max(body, 0.075 * fresh * smoothstep(0.1, 0.5, v) * mix(0.35, 1.0, ends));
		float px = (1.0 - v) / max(fwidth(v), 1e-5);
		float line = smoothstep(4.0, 1.2, px) * smoothstep(-0.2, 0.8, px);
		float flare = exp(-(1.0 - v) * 26.0) * (0.35 + 0.65 * hair2);
		rim = (line * mix(0.5, 1.0, ends) + flare * 0.55 * ends) * fresh;
	} else if (kind < 1.5 || (kind > 2.5 && kind < 3.5)) {
		vec2 p = (vec2(u, v) - 0.5) * 2.0 * SQUARE;
		float r = length(p);
		float a = atan(p.y, p.x);
		float rays = grain(vec2(cos(a), sin(a)) * (0.55 + r * 0.06) + s);
		float inside = smoothstep(1.0, 1.0 - 2.0 * fwidth(r), r);
		float edge_px = (1.0 - r) / max(fwidth(r), 1e-5);
		if (kind < 1.5) {
			float dust = grain(p * 0.35 + s) * 0.6 + rays * 0.5;
			float split = 1.0 - smoothstep(0.02, 0.14, texture(crack_tex, p * 0.42 + s).r);
			body = inside * (0.1 + 0.5 * smoothstep(0.35, 1.0, r) * smoothstep(0.35 + gone * 0.6, 0.95 + gone * 0.3, dust)) * mix(fresh, 1.0, 0.35);
			rim = inside * (smoothstep(5.0, 1.5, edge_px) + exp(-(1.0 - r) * 14.0) * rays * 0.5 + split * smoothstep(0.2, 0.9, r) * 0.28) * fresh;
		} else {
			float back = (1.0 - r) / 0.34;                  // how far behind the front
			float torn = rays * 0.75 + grain(p * 0.6 + s) * 0.4;
			body = inside * smoothstep(1.0, 0.0, back) * smoothstep(0.35 + gone * 0.5, 0.95 + gone * 0.3, torn + 0.25 * (1.0 - back)) * 0.75;
			rim = inside * exp(-(1.0 - r) * 34.0) * (0.25 + 0.75 * rays) * fresh;
		}
	} else if (kind < 2.5) {
		// A stab: thin where it started, as wide as the hit area at the point,
		// torn into hairs, with no border. Only its nose is bright.
		float hair = grain(vec2(u * 0.12 + s, v * 0.9 + s)) * 0.6 + grain(vec2(u * 0.24 + s, v * 2.6 - s)) * 0.5;
		float across = abs(v - 0.5) * 2.0;
		float nose = sqrt(max(1.0 - pow(max(u - 0.72, 0.0) / 0.28, 2.0), 0.0));
		float wide = mix(0.12, 1.0, smoothstep(0.0, 0.7, u)) * nose;
		float in_it = smoothstep(wide, wide * 0.35, across + (hair - 0.5) * 0.35 * wide) * step(across, wide);
		body = in_it * smoothstep(0.0, 0.5, u) * smoothstep(1.0, 0.95, u) * (0.12 * fresh + 0.68 * smoothstep(0.25 + gone * 0.6, 0.85 + gone * 0.4, hair + 0.2 * u));
		float d = u - (0.95 - 0.3 * across * across);        // how far from the curved front
		float front = exp(-d * d * 520.0) * smoothstep(1.0, 0.55, across) * smoothstep(1.0, 0.965, u);
		rim = (front * (0.45 + 0.55 * hair) + in_it * exp(-across * 9.0) * u * u * 0.45) * fresh;
	} else {
		body = 0.22 * fresh;
	}
	body = clamp(body, 0.0, 1.0);
	rim = clamp(rim, 0.0, 1.0);
	COLOR = vec4(ash * body * (1.0 - rim) + steel * rim * 0.95, max(body, rim * 0.75));
}

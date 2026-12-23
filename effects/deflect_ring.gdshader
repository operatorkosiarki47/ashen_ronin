shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// THE DEFLECT RING on the floor around the hero (effects/deflect_cue.gd).
//   coming : a dark groove (the TARGET) and a burning ring closing in on it
//   NOW    : the groove fills with white-gold light and drains like a clock:
//            while there is light left, a deflect still works
//   peril  : no groove, no gold: a spiked red saw blade (dodge!)
//   mark   : where the ring stood when you pressed (gold = good, grey = early)

uniform float half_size = 170.0;     // the quad's half width in ring pixels
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float ring_r = 120.0;
uniform float near_r = 46.0;
uniform float heat = 0.0;            // 0 = just appeared, 1 = about to be NOW
uniform float now = 0.0;             // 1 while the window is open
uniform float left = 1.0;            // how much of the window is left
uniform float flash = 0.0;
uniform float peril = 0.0;
uniform float facing = 0.0;          // where the blow comes from (radians)
uniform float mark_r = 0.0;
uniform float mark_a = 0.0;
uniform vec4 mark_color : source_color = vec4(1.0);

float line(float d, float w) { return smoothstep(w, 0.0, abs(d)); }

float hash(float n) { vec3 p = fract(vec3(n) * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float ripple(float a, float n, float seed) {   // smooth noise around the circle
	float x = a / 6.2831853 * n;
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(mod(i, n) + seed), hash(mod(i + 1.0, n) + seed), f);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * half_size;
	float r = length(p);
	float a = atan(p.y, p.x);
	float turn = abs(mod(a - facing + 3.14159265, 6.2831853) - 3.14159265);   // 0 = toward the attacker
	float front = smoothstep(1.15, 0.25, turn);
	vec3 glow = vec3(0.0);
	float dark = 0.0;
	vec3 hot = mix(tint.rgb, vec3(1.0), 0.65);

	if (peril < 0.5) {
		// The target: a dark groove with two fine edges and four ticks.
		float groove = smoothstep(9.0, 6.0, abs(r - near_r));
		dark += groove * (0.35 + 0.3 * heat);
		float edges = line(r - near_r - 7.0, 1.3) + line(r - near_r + 7.0, 1.3);
		glow += tint.rgb * edges * (0.3 + 0.45 * heat);
		float tick = abs(mod(a - facing + 0.7853982, 1.5707963) - 0.7853982);
		glow += tint.rgb * smoothstep(0.05, 0.03, tick) * smoothstep(8.0, 4.0, abs(r - near_r - 11.0)) * (0.4 + 0.5 * heat);
		if (now < 0.5 && ring_r > near_r) {
			// The closing ring: a sharp hot front, a burning tail behind it.
			float d = r - ring_r;
			float flick = ripple(a + TIME * 0.6, 26.0, 3.0);
			float tail = step(0.0, d) * exp(-d / (7.0 + 15.0 * flick)) * (0.35 + 0.45 * heat);
			float core = line(d, 2.2 + 1.8 * heat + 1.6 * front);
			dark += line(d, 6.0) * 0.4;
			float strength = (0.45 + 0.55 * heat) * (0.6 + 0.7 * front);
			glow += (mix(tint.rgb, hot, heat) * core * 1.1 + tint.rgb * tail * 0.6) * strength;
		}
		// NOW: the groove is full of light, draining from the back to the front.
		if (now > 0.5) {
			float lit = smoothstep(left * 3.3 + 0.08, left * 3.3 - 0.08, turn);
			float body = smoothstep(8.0, 5.0, abs(r - near_r));
			glow += hot * body * lit * 0.95;
			glow += tint.rgb * exp(-abs(r - near_r) / 11.0) * (0.35 + 0.5 * lit);
			float rays = pow(ripple(a, 40.0, 11.0), 5.0) * smoothstep(near_r + 60.0, near_r + 6.0, r) * step(near_r, r);
			glow += tint.rgb * rays * (0.35 + 0.9 * flash);
			glow += tint.rgb * smoothstep(near_r, 0.0, r) * 0.12;
		}
	} else {
		// PERIL: a spiked, turning saw blade. Nothing to match: get out.
		float saw = fract((a + TIME * (1.2 + 2.0 * heat)) / 6.2831853 * 14.0);
		float base = now > 0.5 ? near_r + 6.0 : ring_r;
		float edge = base + saw * (9.0 + 9.0 * heat);
		float blade = smoothstep(edge + 1.0, edge - 1.0, r) * smoothstep(base - 6.0, base - 3.0, r);
		dark += blade * 0.55 + smoothstep(base + 26.0, base, r) * smoothstep(base - 26.0, base, r) * 0.25;
		glow += tint.rgb * blade * (0.45 + 0.65 * heat + 0.6 * now);
		glow += tint.rgb * line(r - base + 4.0, 1.8) * 0.9;
		float hatch = smoothstep(0.62, 0.7, abs(fract((p.x + p.y) / 15.0 - TIME * 0.8) - 0.5) * 2.0);
		glow += tint.rgb * hatch * smoothstep(base, base - 8.0, r) * (0.1 + 0.16 * heat + 0.25 * now);
	}
	// The pop as it turns: a thin ring racing outward.
	float wave = near_r + (1.0 - flash) * 75.0;
	glow += hot * line(r - wave, 2.0 + 5.0 * flash) * flash * 0.9;
	// Where you pressed.
	glow += mark_color.rgb * line(r - mark_r, 2.6) * mark_a;
	dark += line(r - mark_r, 5.0) * mark_a * 0.5;

	float fade = smoothstep(half_size, half_size - 26.0, r);
	COLOR = vec4(glow * fade * COLOR.a, clamp(dark, 0.0, 0.85) * fade * COLOR.a);
}

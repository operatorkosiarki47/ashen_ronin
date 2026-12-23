shader_type canvas_item;
render_mode unshaded, blend_disabled;
// SCULPTS ONE SHAPE of a figure (tools/paint/figure.gd draws them one over the
// other). From the outline alone it makes a rounded, worn, painted thing:
// exact distance to the edge -> height -> normal -> light, plus what it is made of.
// pass_kind 0 = painted colour, 1 = normal map, 2 = coverage.

uniform sampler2D under : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 pts[240];
uniform int count = 0;
uniform vec4 box;                 // x, y, w, h of the shape (figure units)
uniform int pass_kind = 0;
uniform float unit_px = 6.0;      // pixels per figure unit
uniform vec4 tone : source_color = vec4(0.3, 0.3, 0.3, 1.0);
uniform vec4 tone2 : source_color = vec4(0.1, 0.08, 0.07, 1.0);   // stains, rust, dirt
uniform float seed = 0.0;

uniform float bulge = 4.0;        // how far in from the edge it stays curved
uniform float depth = 1.0;        // how strongly it is curved
uniform float fray = 0.3;         // chipped edge: size
uniform float fray_freq = 0.6;    // ...and how fine
uniform float tear = 0.0;         // torn hem: how deep the rips go
uniform float tear_from = 0.55;   // from this height (0 top, 1 bottom) down
uniform float tear_freq = 0.35;
uniform float grain_angle = 1.5708;   // the way folds, fibres and scratches run
uniform float fold = 0.0;         // big soft folds
uniform float fold_freq = 0.25;
uniform float fibre = 0.0;        // fine lines (straw, hair, wood)
uniform float fibre_freq = 2.0;
uniform float dent = 0.0;         // lumps
uniform float dent_freq = 0.2;
uniform float crack = 0.0;
uniform float crack_freq = 0.12;
uniform float stain = 0.3;
uniform float wear = 0.3;         // pale worn edges
uniform float ash = 0.25;         // ash lying on everything that faces up
uniform float gloss = 0.0;        // metal, wet things
uniform float ink = 0.55;         // dark contour inside the edge
uniform float shadow = 0.6;       // shadow it throws on what lies under it
uniform float low_dark = 0.35;    // darker toward its bottom
uniform float glow = 0.0;         // 1 = burning by itself
uniform float bevel_blade = 0.0;  // 1 = ground like a blade (two flat planes)
uniform bool cut = false;         // erase instead of paint

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float noise(vec2 p) {
	p += seed * 17.31 + 200.0;
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03;
		a *= 0.5;
	}
	return v / 0.94;
}
// Distance to the nearest border between random cells: cracks.
float cells(vec2 p) {
	p += seed * 7.7 + 100.0;
	vec2 i = floor(p), f = fract(p);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash(i + g), hash(i + g + 71.7));
		float d = length(g + o - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}
float polygon(vec2 p) {
	float d = 1e9;
	float s = 1.0;
	for (int i = 0, j = count - 1; i < count; j = i, i++) {
		vec2 e = pts[j] - pts[i];
		vec2 w = p - pts[i];
		vec2 b = w - e * clamp(dot(w, e) / max(dot(e, e), 1e-6), 0.0, 1.0);
		d = min(d, dot(b, b));
		bvec3 c = bvec3(p.y >= pts[i].y, p.y < pts[j].y, e.x * w.y > e.y * w.x);
		if (all(c) || all(not(c))) s = -s;
	}
	return s * sqrt(d);
}
// The distance with a hand-worn edge.
float edge(vec2 p) {
	vec2 q = p + (vec2(fbm(p * fray_freq), fbm(p * fray_freq + 50.0)) - 0.5) * fray * 2.2;
	float d = polygon(q);
	if (tear > 0.0) {
		float t = smoothstep(tear_from, 1.0, (p.y - box.y) / box.w);
		float along = p.x * tear_freq + (noise(p * 0.12) - 0.5) * 1.5;
		float rip = pow(noise(vec2(along, 3.0 + p.y * 0.02)), 2.0) + 0.45 * noise(vec2(along * 3.1, 9.0 + p.y * 0.05));
		float hole = smoothstep(0.72, 0.8, fbm(p * tear_freq * 0.8 + 31.0)) * t;
		d = max(d, d + rip * tear * t);
		d = max(d, hole * tear * 0.3 - 0.4);
	}
	return d;
}
float height(vec2 p, float d) {
	float x = clamp(-d / bulge, 0.0, 1.0);
	float h = bulge * sqrt(max(1.0 - (1.0 - x) * (1.0 - x), 0.0)) * depth;
	if (bevel_blade > 0.5) {
		h = min(-d, bulge) * depth;
	}
	vec2 g = vec2(cos(grain_angle), sin(grain_angle));
	vec2 q = vec2(dot(p, g), dot(p, vec2(-g.y, g.x)));   // x along the grain, y across it
	if (fold > 0.0) {
		float sway = (fbm(q * 0.06) - 0.5) * 9.0;
		float f = noise(vec2(q.x * 0.03, (q.y + sway) * fold_freq));
		f = mix(f, 1.0 - abs(f * 2.0 - 1.0), 0.65);
		h += f * fold * 3.2;
	}
	if (fibre > 0.0) {
		h += (noise(vec2(q.x * fibre_freq * 0.07, q.y * fibre_freq)) - 0.5) * fibre;
	}
	if (dent > 0.0) {
		h += (fbm(p * dent_freq) - 0.5) * dent * 3.0;
	}
	if (crack > 0.0) {
		float c = cells(p * crack_freq + (fbm(p * 0.3) - 0.5) * 0.9);
		h -= (1.0 - smoothstep(0.0, 0.07, c)) * crack * smoothstep(0.35, 0.6, noise(p * crack_freq * 0.7 + 9.0));
	}
	return h;
}

void fragment() {
	vec4 dst = texture(under, SCREEN_UV);
	vec2 margin = vec2(5.0);
	vec2 p = box.xy - margin + UV * (box.zw + margin * 2.0);
	float d = edge(p);
	float aa = 0.6 / unit_px;
	float a = smoothstep(aa, -aa, d) * tone.a;
	// (The copied background has no usable alpha: colours are kept multiplied by
	// their coverage, and pass 2 paints the coverage itself.)
	if (cut) {
		COLOR = vec4(dst.rgb * (1.0 - a), 1.0);
	} else if (pass_kind == 2) {
		COLOR = vec4(vec3(a + dst.r * (1.0 - a)), 1.0);
	} else {
		float e = 0.22;
		float h = height(p, d);
		float hx = height(p + vec2(e, 0.0), edge(p + vec2(e, 0.0)));
		float hy = height(p + vec2(0.0, e), edge(p + vec2(0.0, e)));
		vec3 n = normalize(vec3((h - hx) / e, (h - hy) / e, 1.15));
		if (pass_kind == 1) {
			n = normalize(vec3(n.xy * (1.0 - 0.6 * glow), n.z));
			vec3 enc = vec3(n.x, -n.y, n.z) * 0.5 + 0.5;
			COLOR = vec4(enc * a + dst.rgb * (1.0 - a), 1.0);
		} else {
			float v = clamp((p.y - box.y) / max(box.w, 0.01), 0.0, 1.0);
			vec3 base = tone.rgb;
			// What it went through.
			float blot = smoothstep(0.42, 0.78, fbm(p * 0.13 + 7.0) * 0.75 + fbm(p * 0.6 + 3.0) * 0.35);
			base = mix(base, tone2.rgb, blot * stain);
			base *= 0.82 + 0.36 * fbm(p * 0.9);
			// Light: a cold weak sky from the upper left, in brushed steps.
			float lit = dot(n, normalize(vec3(-0.5, -0.72, 0.55)));
			float brush = (fbm(vec2(p.x + p.y, p.y - p.x) * vec2(0.9, 0.25)) - 0.5) * 0.28;
			float l = clamp(lit * 0.5 + 0.42 + brush, 0.0, 1.0);
			float steps = mix(l, floor(l * 4.0 + 0.5) / 4.0, 0.4);
			vec3 dark = base * vec3(0.17, 0.17, 0.2) + vec3(0.006, 0.006, 0.01);
			vec3 light = base * 1.45 + vec3(0.035, 0.038, 0.042);
			vec3 col = steps < 0.55 ? mix(dark, base * 0.8, smoothstep(0.1, 0.55, steps)) : mix(base * 0.8, light, smoothstep(0.55, 0.95, steps));
			// A breath of warm bounce from below right.
			col += base * vec3(0.3, 0.14, 0.05) * smoothstep(0.3, 0.9, dot(n, normalize(vec3(0.75, 0.45, 0.3)))) * 0.45;
			// Metal and wet things shine.
			vec3 hv = normalize(normalize(vec3(-0.5, -0.72, 0.55)) + vec3(0.0, 0.0, 1.0));
			col += mix(vec3(0.75, 0.8, 0.86), base * 2.0, 0.3) * pow(max(dot(n, hv), 0.0), 26.0) * gloss * (0.5 + 0.7 * fbm(p * 1.3));
			// Worn edges.
			float rim = smoothstep(1.5, 0.35, -d) * smoothstep(0.35, 0.7, fbm(p * 0.8 + 21.0) + 0.12);
			col = mix(col, base * 1.7 + vec3(0.09), rim * wear * smoothstep(-0.4, 0.5, lit));
			// Ash has settled on whatever faces the sky.
			float up = smoothstep(0.35, 0.8, -n.y + (fbm(p * 0.7 + 60.0) - 0.5) * 0.7);
			col = mix(col, vec3(0.42, 0.415, 0.41) * (0.65 + 0.5 * noise(p * 3.0)), up * ash);
			// Ink: the painter's dark contour, heavier on the shadow side.
			float w = mix(0.35, 1.0, smoothstep(0.5, -0.5, lit)) * (0.55 + 0.9 * noise(p * 0.5));
			col *= 1.0 - ink * smoothstep(w, w * 0.25, -d);
			// Cracks and deep folds are black.
			if (crack > 0.0) {
				float c = cells(p * crack_freq + (fbm(p * 0.3) - 0.5) * 0.9);
				col *= 1.0 - 0.8 * min(crack, 1.0) * (1.0 - smoothstep(0.01, 0.06, c)) * smoothstep(0.35, 0.6, noise(p * crack_freq * 0.7 + 9.0));
			}
			col *= 1.0 - low_dark * v * v;
			if (glow > 0.0) {
				float core = smoothstep(0.0, bulge, -d);
				vec3 fire = mix(tone2.rgb, tone.rgb, smoothstep(0.0, 0.6, core)) * (0.75 + 0.5 * fbm(p * 0.8));
				col = mix(col, fire, glow);
			}
			// The shadow it throws on what is already there.
			float s = polygon(p - vec2(0.9, 1.7));
			vec3 below = dst.rgb * (1.0 - shadow * exp(-max(s, 0.0) / 1.5) * step(-30.0, s));
			COLOR = vec4(clamp(col, 0.0, 1.0) * a + below * (1.0 - a), 1.0);
		}
	}
}

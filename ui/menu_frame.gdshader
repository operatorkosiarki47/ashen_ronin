shader_type canvas_item;
// THE MENU'S STONEWORK (menu_kit.gd: frame()).
//   shape 0  a VEIL of soot with torn edges, between two hairlines of thorns
//   shape 1  a pointed GOTHIC ARCH: a niche cut into weathered stone
//   shape 2  an INSCRIPTION: a hairline under the words, for buttons
// `hot` (0..1) = chosen: an ember wakes inside.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 size = vec2(400.0, 200.0);
uniform int shape = 0;
uniform vec4 fill : source_color = vec4(0.034, 0.034, 0.039, 0.9);
uniform vec4 metal : source_color = vec4(0.53, 0.49, 0.42, 1.0);
uniform vec4 stone : source_color = vec4(0.235, 0.228, 0.22, 1.0);
uniform vec4 ember : source_color = vec4(0.66, 0.26, 0.09, 1.0);
uniform float hot = 0.0;
uniform float wall = 14.0;       // how thick the arch is
uniform float sharp = 1.0;       // how pointed
uniform float lines = 1.0;       // the hairlines (0 = none)
uniform float seed = 0.0;
varying vec2 p;
varying vec4 tint;

float tex(vec2 v) {
	return texture(noise_tex, v).r;
}
void vertex() {
	p = VERTEX;
	tint = COLOR;
}
// Distance inwards from the edge of the arch.
float arch(vec2 q) {
	float w = size.x;
	float r = w * sharp;
	float rise = sqrt(max(r * r - (r - w * 0.5) * (r - w * 0.5), 1.0));
	if (q.y < rise) {
		return min(r - length(q - vec2(r, rise)), r - length(q - vec2(w - r, rise)));
	}
	return min(q.x, w - q.x);
}
// A thorned hairline at height `y`: thin, broken, barbs on both sides.
float thorns(vec2 q, float y, float half_w, float aa) {
	float x = q.x - size.x * 0.5;
	float wob = (tex(vec2(q.x * 0.004 + seed, 0.3)) - 0.5) * 5.0;
	float d = q.y - y - wob * smoothstep(20.0, 60.0, abs(x));
	float l = 1.0 - smoothstep(0.55, 0.55 + aa, abs(d));
	float k = q.x / 38.0 + seed;
	float id = floor(k);
	float f = (fract(k) - 0.5) * 38.0;
	float side = mod(id, 2.0) < 1.0 ? -1.0 : 1.0;
	float hh = 3.0 + 4.0 * fract(id * 0.618);
	float up = d * side / hh;
	float barb = (1.0 - smoothstep(0.0, aa, abs(f + up * 3.0) - 1.9 * (1.0 - up))) * step(0.0, up) * step(up, 1.0);
	l = max(l, barb * step(26.0, abs(x)));
	// the finial: a thin lozenge between two leaves
	float fin = 1.0 - smoothstep(0.0, aa, abs(x) * 1.0 + abs(d) * 0.42 - 4.2);
	fin = max(fin, 1.0 - smoothstep(0.0, aa, abs(abs(x) - 11.0) * 0.55 + abs(d) * 1.0 - 2.4));
	l = max(l * smoothstep(4.0, 7.0, abs(x)), fin);
	float gone = smoothstep(half_w, half_w * 0.45, abs(x));
	return l * gone * (0.45 + 0.75 * tex(vec2(q.x * 0.011, 0.7 + seed)));
}
void fragment() {
	float aa = max(fwidth(p.x), 0.001) * 1.3;
	vec2 np = p / 1080.0;
	float big = tex(np * 1.6 + seed);
	float mid = tex(np * 6.0 + seed);
	float fine = tex(np * 24.0);
	vec3 col = fill.rgb * (0.7 + 0.75 * big);
	float a = fill.a;
	float flick = 0.88 + 0.12 * sin(TIME * 2.9 + seed * 9.0) * sin(TIME * 6.7);
	if (shape == 1) {
		vec2 q = p + (vec2(tex(np * 14.0), tex(np * 14.0 + 0.4)) - 0.5) * 3.0;
		float d = arch(q);
		float inside = smoothstep(0.0, aa * 1.5, d - (mid - 0.45) * 2.5);
		float low = p.y / size.y;
		// the dark of the niche, deeper toward the top
		col *= mix(0.35, 1.25, low);
		float in_d = d - wall;
		col *= 0.4 + 0.6 * smoothstep(0.0, wall * 1.6, in_d);
		col += ember.rgb * hot * flick * (0.42 * exp(-(size.y - p.y) / (size.y * 0.3)) * (0.5 + big) + 0.05);
		a = mix(fill.a, 1.0, 0.6);
		if (d < wall) {
			// two mouldings: a fat roll and a hollow, lit from the upper left
			float u = clamp(d / wall, 0.0, 1.0);
			vec2 g = vec2(arch(q + vec2(1.0, 0.0)) - arch(q - vec2(1.0, 0.0)), arch(q + vec2(0.0, 1.0)) - arch(q - vec2(0.0, 1.0))) * 0.5;
			float roll = u < 0.55 ? cos(u / 0.55 * 3.1416) : -cos((u - 0.55) / 0.45 * 3.1416) * 0.7;
			float lit = 0.42 + roll * dot(g, vec2(0.5, 0.72)) * 0.75;
			lit *= 0.55 + 0.45 * mid + 0.45 * fine;
			float stain = tex(vec2(np.x * 15.0, np.y * 1.2 + seed));
			lit *= 1.0 - 0.5 * smoothstep(0.5, 0.72, stain);
			float groove = smoothstep(0.07, 0.0, abs(u - 0.55)) * 0.7 + smoothstep(0.1, 0.0, 1.0 - u) * 0.7;
			vec3 st = stone.rgb * lit * 1.75 * (1.0 - groove);
			// blocks: a joint now and then
			float along = p.y < size.x * 0.8 ? atan(p.y - size.x * 0.8, p.x - size.x * 0.5) * size.x * 0.55 : p.y;
			st *= 1.0 - 0.45 * smoothstep(0.47, 0.5, abs(fract(along / 46.0 + seed) - 0.5));
			st += vec3(0.3, 0.292, 0.28) * smoothstep(0.24, 0.0, u) * max(-g.y, 0.0) * 0.0;
			st += vec3(0.27, 0.262, 0.25) * smoothstep(0.3, 0.02, u) * clamp(g.y, 0.0, 1.0) * (0.3 + mid);    // ash on the outer slope
			st += ember.rgb * hot * flick * smoothstep(0.35, 1.0, u) * smoothstep(0.1, 1.0, low) * 0.85;
			col = st;
			a = 1.0;
		}
		float hair = 1.0 - smoothstep(0.5, 0.5 + aa, abs(in_d - 4.0 - 2.5 * abs(sin(p.y * 0.09)) * step(p.y, size.x * 0.75)));
		col += metal.rgb * hair * lines * (0.2 + 0.7 * hot) * (0.3 + mid);
		a *= inside;
	} else if (shape == 0) {
		vec2 e = min(p, size - p);
		float torn = (big - 0.5) * 60.0 + (mid - 0.5) * 34.0 + (fine - 0.5) * 9.0;
		float soft = smoothstep(-4.0, 46.0, e.x + torn * 0.75) * smoothstep(-2.0, 26.0, e.y + torn * 0.35);
		a *= soft;
		col += ember.rgb * hot * flick * 0.2 * exp(-(size.y - p.y) / (size.y * 0.4)) * (0.4 + big);
		float l = max(thorns(p, 10.0, size.x * 0.5, aa), thorns(p, size.y - 10.0, size.x * 0.5, aa)) * lines;
		vec3 m = metal.rgb * mix(0.85, 1.5, hot);
		col = mix(col, m, l);
		a = max(a, l);
	} else {
		float x = abs(p.x / size.x - 0.5) * 2.0;
		float torn = (mid - 0.5) * 0.3;
		float body = smoothstep(1.0, 0.55, x + torn) * smoothstep(0.0, 0.3, p.y / size.y + torn) * smoothstep(1.0, 0.8, p.y / size.y);
		col += ember.rgb * hot * flick * 0.42 * exp(-(size.y - p.y) / (size.y * 0.32)) * smoothstep(1.0, 0.1, x) * (0.5 + big);
		a *= body;
		float y = size.y - 5.0;
		float l = (1.0 - smoothstep(0.55, 0.55 + aa, abs(p.y - y))) * smoothstep(1.0, 0.5, x) * (0.5 + 0.7 * mid);
		float fin = 1.0 - smoothstep(0.0, aa, abs(p.x - size.x * 0.5) + abs(p.y - y) * 0.9 - 3.4);
		l = max(l, fin) * lines;
		vec3 m = mix(metal.rgb, vec3(0.86, 0.52, 0.27), hot * 0.8) * mix(0.9, 1.25, hot);
		col = mix(col, m, l);
		a = max(a, l);
	}
	COLOR = vec4(col, a) * tint;
}

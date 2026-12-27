shader_type canvas_item;
// A PAINTED FIGURE COMING APART (enemies/ruin.gd): lit like figure_lit, and as
// `ruin` grows, cracks spread over him from a few sick spots, chips drop out of
// the surface, and what burns inside him shows through.

#include "res://effects/light_map.gdshaderinc"

uniform float relief = 1.0;
uniform float lift = 1.12;
uniform float ruin = 0.0;            // 0 whole .. 1 about to fall
uniform float shock = 0.0;           // a piece just broke off: the cracks flare
uniform vec3 inner = vec3(1.0, 0.45, 0.15);   // the light inside him
uniform float seed = 0.0;

varying vec2 spot;

vec2 hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.xx + p3.yz) * p3.zy);
}

// Distance to the nearest border between cells, and that cell's own number.
vec3 cells(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 near = vec2(0.0);
	vec2 who = vec2(0.0);
	float best = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + hash2(n + g + seed) - f;
			float d = dot(r, r);
			if (d < best) { best = d; near = r; who = n + g; }
		}
	}
	float border = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + hash2(n + g + seed) - f;
			vec2 away = r - near;
			if (dot(away, away) > 0.0001) {
				border = min(border, dot(0.5 * (near + r), normalize(away)));
			}
		}
	}
	return vec3(border, hash2(who + 7.7 + seed));
}

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x), mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, f.x), f.y);
}

void vertex() {
	spot = VERTEX;
	lit_at = place_in_light(MODEL_MATRIX, VERTEX);
	lit_axes = axes_in_light(MODEL_MATRIX);
}

void fragment() {
	vec4 c = COLOR;
	if (ruin > 0.01 && c.a > 0.01) {
		vec2 p = spot + (vec2(soft(spot * 0.16), soft(spot * 0.16 + 9.0)) - 0.5) * 7.0;
		float sick = soft(spot * 0.036 + seed);                       // where he gives way first
		float gone = 1.0 - smoothstep(ruin * 1.15 - 0.12, ruin * 1.15 + 0.06, sick);
		vec3 big = cells(p / 17.0);
		vec3 small = cells(p / 7.5 + 3.0);
		float wide = 0.03 + 0.075 * ruin;
		float crack = smoothstep(wide, wide * 0.35, big.x) * gone;
		crack = max(crack, smoothstep(0.07, 0.02, small.x) * gone * smoothstep(0.35, 0.9, ruin) * 0.8);
		float chip = step(big.y, ruin * 0.24 - 0.03) * gone * smoothstep(0.02, 0.07, big.x);
		// The edge of a crack catches the light, its bottom is black...
		float lip = smoothstep(wide * 2.4, wide * 1.2, big.x) * gone * (1.0 - crack);
		c.rgb = mix(c.rgb, c.rgb * 1.3 + 0.02, lip * 0.5);
		c.rgb = mix(c.rgb, c.rgb * 0.16, chip);
		c.rgb = mix(c.rgb, vec3(0.012), crack);
		// ...until what is inside him burns through.
		float beat = 0.75 + 0.25 * sin(TIME * (2.0 + 3.0 * ruin) + sick * 9.0);
		float heat = smoothstep(0.3, 1.0, ruin) * beat + shock * 1.6;
		c.rgb += inner * heat * (crack * smoothstep(wide * 0.8, 0.0, big.x) * 1.5 + chip * 0.16);
	}
	if (light_area.z > 0.0) {
		vec3 here = light_here();
		vec2 n = lit_axes.xy * NORMAL.x + lit_axes.zw * NORMAL.y;
		float facing = 0.95 + dot(n, light_side(here)) * 1.05 * relief;
		c.rgb *= 1.0 + here * lift * clamp(facing, 0.25, 2.2) / light_dark;
	}
	COLOR = c;
}

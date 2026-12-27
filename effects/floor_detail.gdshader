shader_type canvas_item;
// THE FLOOR AS IT IS SHOWN: the finished picture (floor_paint.gdshader, then
// floor_soft.gdshader), whose every slab edge, crack and ash drift catches the
// lights, and whose water and ice mirror them. Cheap: two picture reads.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 area = vec2(1720.0, 1050.0);
uniform sampler2D slope_tex : repeat_disable, filter_linear;   // which way it leans (floor_soft.gdshader)
uniform float rain = 0.0;
uniform vec4 sky : source_color = vec4(0.3, 0.32, 0.35, 1.0);

// He rose again and the floor split (levels/arena_turn.gd).
uniform float split = 0.0;            // how far from `heart` it has torn, 0..1
uniform float split_wide = 1.0;
uniform float split_seed = 0.0;
uniform vec2 heart = vec2(860.0, 525.0);
uniform vec3 split_color = vec3(1.0, 0.4, 0.1);

#include "res://effects/light_map.gdshaderinc"

void vertex() {
	lit_at = place_in_light(MODEL_MATRIX, VERTEX);
	lit_axes = axes_in_light(MODEL_MATRIX);
}

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + 71.3));
}
// How far this spot is from the nearest border between shattered slabs.
float border(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	vec2 near = vec2(0.0);
	float best = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < best) { best = d; near = r; }
		}
	}
	float b = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + hash2(n + g) - f;
			vec2 away = r - near;
			if (dot(away, away) > 0.0001) { b = min(b, dot(0.5 * (near + r), normalize(away))); }
		}
	}
	return b;
}

// How much of the fine detail stays (the same number as in floor_soft.gdshader),
// and how dark the floor lies under the fighters.
uniform float detail = 0.36;
uniform float dim = 0.5;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 slope = (texture(slope_tex, UV).rg - 0.50196) * 1.2 * (0.25 + detail * 0.5);
	float mirror = 1.0 - c.a;
	vec2 w = UV * area;
	if (mirror > 0.03) {   // a dead sky slides over still water
		float cloud = texture(grain_tex, w * vec2(1.0, 2.2) / 900.0 + vec2(TIME * 0.004, 0.0)).r;
		float shine = smoothstep(0.52, 0.72, cloud);
		c.rgb += sky.rgb * shine * mirror * 0.42;
		slope = mix(slope, vec2(cloud - 0.5) * 0.4, mirror);
	}
	if (rain > 0.0) {   // drops
		vec2 g = w * vec2(1.0, 1.8) / 46.0;
		vec2 cell = floor(g);
		float t = TIME * 0.9 + hash(cell) * 7.0;
		vec2 mid = 0.3 + 0.4 * vec2(hash(cell + floor(t) * 1.7), hash(cell + 40.0 + floor(t)));
		float d = length(fract(g) - mid);
		float age = fract(t) * 3.0;
		float ring = smoothstep(0.05, 0.0, abs(d - age * 0.3)) * max(1.0 - age, 0.0);
		c.rgb += sky.rgb * ring * rain * (0.18 + mirror * 0.5);
	}
	vec3 glow = vec3(0.0);
	if (split > 0.0 && c.a > 0.3) {
		vec2 far = (w - heart) * vec2(1.0, 1.35);
		float reach = split * 1150.0;
		float d = length(far);
		if (d < reach) {
			vec2 rough = (vec2(texture(grain_tex, w / 1500.0 + split_seed).r, texture(grain_tex, w / 1500.0 + split_seed + 0.5).r) - 0.5) * 150.0;
			rough += (vec2(texture(grain_tex, w / 330.0).r, texture(grain_tex, w / 330.0 + 0.5).r) - 0.5) * 20.0;
			float b = border((w * vec2(1.0, 1.45) + rough) / 250.0 + split_seed * 40.0) * 250.0;
			float some = texture(grain_tex, w / 1500.0 + 0.21 + split_seed).r;     // some seams stay shut
			float open = smoothstep(0.36, 0.6, some + 0.16 * exp(-d / 260.0)) * smoothstep(reach, reach - 240.0, d);
			float wide = (2.0 + 7.0 * open) * open * split_wide * (0.35 + 1.3 * texture(grain_tex, w / 420.0).r);
			float gap = smoothstep(wide, wide * 0.7, b) * step(0.02, open);
			float lip = smoothstep(wide + 7.0, wide, b) * open;
			c.rgb = mix(c.rgb, c.rgb * 0.45, lip);
			c.rgb = mix(c.rgb, vec3(0.004), gap);
			float beat = 0.8 + 0.2 * sin(TIME * 1.7 + some * 14.0);
			float deep = smoothstep(wide * 0.9, 0.0, b);
			glow = split_color * (gap * (0.03 + 0.17 * deep * deep * deep) + 0.022 * open * exp(-b / (16.0 * split_wide + 6.0))) * beat;
			slope = mix(slope, vec2(0.0), gap);
		}
	}
	// (a step darker than the fighters: they must stand out from it)
	vec3 seen = c.rgb * dim + glow;
	if (light_area.z > 0.0) {
		vec3 here = light_here();
		float facing = clamp(1.0 + dot(slope, light_side(here)) * 1.3, 0.3, 2.0);
		seen += here * (seen * facing + 0.16 * mirror * here) / light_dark;
	}
	COLOR = vec4(seen, step(0.008, c.a));
}

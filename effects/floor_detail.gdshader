shader_type canvas_item;
// THE FLOOR AS IT IS SHOWN: the finished picture (floor_paint.gdshader), whose
// every slab edge, crack and ash drift catches the lights, and whose water and
// ice mirror them. Cheap: a handful of picture reads.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 area = vec2(1720.0, 1050.0);
uniform float relief = 5.0;
uniform float rain = 0.0;
uniform vec4 sky : source_color = vec4(0.3, 0.32, 0.35, 1.0);

varying vec2 tilt;
varying float mirror;

float bright(sampler2D pic, vec2 uv) {
	return dot(texture(pic, uv).rgb, vec3(0.33));
}
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * 1.3;
	vec2 slope = vec2(bright(TEXTURE, UV - vec2(px.x, 0.0)) - bright(TEXTURE, UV + vec2(px.x, 0.0)), bright(TEXTURE, UV - vec2(0.0, px.y)) - bright(TEXTURE, UV + vec2(0.0, px.y))) * relief;
	slope = clamp(slope, vec2(-0.6), vec2(0.6));
	mirror = 1.0 - c.a;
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
	// (a step darker than the fighters: they must stand out from it)
	tilt = slope;
	COLOR = vec4(c.rgb * 0.74, step(0.008, c.a));
}

void light() {
	float facing = clamp(1.0 + dot(tilt, LIGHT_DIRECTION.xy) * 1.3, 0.3, 2.0);
	vec3 seen = COLOR.rgb * facing + vec3(0.16) * mirror * LIGHT_COLOR.rgb;
	LIGHT = vec4(LIGHT_COLOR.rgb * seen * LIGHT_ENERGY, LIGHT_COLOR.a);
}

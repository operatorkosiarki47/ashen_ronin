shader_type canvas_item;
render_mode unshaded;
// BEHIND THE PAUSE AND END SCREENS: the fight loses its colour and focus,
// the dark closes in from the edges, and ash keeps falling.

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.5, 0.5, 0.52, 1.0);
uniform float dark = 0.7;
uniform vec2 px = vec2(1152.0, 648.0);
uniform float open = 1.0;       // 0 = not there yet

float hash(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec3 c = vec3(0.0);
	vec2 o = SCREEN_PIXEL_SIZE * 5.0 * open;
	float lod = 2.6 * open;
	for (int k = 0; k < 6; k++) {
		float a = float(k) * 1.0472;
		c += textureLod(screen_tex, SCREEN_UV + vec2(cos(a), sin(a)) * o, lod).rgb;
	}
	c /= 6.0;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(g) * tint.rgb * 2.1, 0.84 * open);
	vec2 q = (UV - 0.5) * vec2(1.15, 1.0);
	float away = length(q);
	float smoke = noise(UV * vec2(5.0, 3.0) + vec2(TIME * 0.03, -TIME * 0.02)) * 0.6 + noise(UV * vec2(13.0, 8.0) - TIME * 0.03) * 0.4;
	float keep = mix(1.0 - dark, (1.0 - dark) * 0.28, smoothstep(0.2, 0.68, away + (smoke - 0.5) * 0.3));
	c *= mix(1.0, keep, open);
	c += tint.rgb * 0.035 * smoke * open * smoothstep(0.75, 0.2, away);
	// Ash.
	float ash = 0.0;
	for (int l = 0; l < 3; l++) {
		float f = float(l);
		float cell = 46.0 + f * 38.0;
		vec2 p = UV * px + vec2(sin(TIME * 0.3 + f * 2.0) * 14.0 + TIME * (4.0 + 3.0 * f), -TIME * (13.0 + 9.0 * f));
		vec2 id = floor(p / cell);
		vec2 at = vec2(hash(id + f * 17.0), hash(id.yx + 5.0 + f)) * 0.7 + 0.15;
		vec2 v = (fract(p / cell) - at) * cell;
		float sz = (0.6 + 0.9 * hash(id + 3.0)) * (0.8 + f * 0.45);
		ash += smoothstep(sz + 0.8, sz - 0.5, length(v * vec2(1.0, 1.5))) * step(0.55, hash(id * 1.7 + f)) * (0.35 - 0.08 * f);
	}
	c += vec3(0.62, 0.6, 0.57) * ash * open * 0.7;
	COLOR = vec4(c, COLOR.a);
}

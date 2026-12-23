shader_type canvas_item;
render_mode unshaded, blend_disabled;
// WHAT THE YEARS DID TO THE FLOOR. Runs ONCE over the painted slabs and is
// kept as a picture: lumpy ground, cracks, drifts of ash, dried stains, still
// black water. The alpha says how dry a spot is (0 = water), for the shader
// that shows the floor every frame (floor_detail.gdshader).

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D crack_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 origin = vec2(-860.0, -510.0);
uniform vec2 area = vec2(1720.0, 1050.0);
uniform vec2 half_size = vec2(800.0, 465.0);
uniform vec2 seed = vec2(0.0);
uniform float ground = 0.0;        // 1 = bare earth instead of slabs
uniform float ash = 0.5;           // how much ash lies about
uniform vec4 ash_color : source_color = vec4(0.4, 0.395, 0.39, 1.0);
uniform float cracks = 0.5;
uniform float crack_size = 420.0;
uniform float stains = 0.5;
uniform vec4 stain_color : source_color = vec4(0.1, 0.088, 0.08, 1.0);
uniform float wet = 0.0;
uniform float ice = 0.0;

float grain(vec2 p) {
	return texture(grain_tex, p).r;
}
// The lie of the land.
float lie(vec2 p) {
	return textureLod(grain_tex, p / 1500.0, 1.0).r * 0.6 + textureLod(grain_tex, p / 520.0 + 0.3, 1.0).r * 0.4;
}
float drift(vec2 p) {
	return grain(p * vec2(0.7, 1.2) / 1250.0 + 0.13) * 0.72 + grain(p * vec2(0.7, 1.2) / 420.0 + 0.4) * 0.28;
}
vec2 slope_of(float h, float hx, float hy) {
	return vec2(h - hx, h - hy);
}

void fragment() {
	vec2 at = origin + UV * area;
	vec2 w = at + seed;
	vec2 m = (at - vec2(0.0, 15.0)) / half_size;
	float edge = smoothstep(0.38, 1.0, length(m * vec2(0.95, 0.95)));   // 0 where the fight is
	vec3 c = texture(TEXTURE, UV).rgb;
	bool nothing = min(c.r, c.b) - c.g > 0.12;   // past the edge (a purple nobody else uses)
	float fine = grain(w / 60.0);
	// Broad, slow changes of tone; then grit.
	c *= 0.72 + 0.56 * grain(w / 900.0 + 0.5);
	c *= mix(0.9, 0.78, edge) + mix(0.2, 0.44, edge) * grain(w / 120.0 + 0.2);
	c *= 0.86 + 0.28 * grain(w / 22.0);
	// Lumpy earth, lit from the upper left.
	float h = lie(w);
	vec2 n = slope_of(h, lie(w + vec2(14.0, 0.0)), lie(w + vec2(0.0, 14.0)));
	float lit = clamp(0.5 - dot(n, vec2(0.7, 0.75)) * 1.9, 0.0, 1.0);
	c *= mix(1.0, 0.5 + lit, ground * mix(0.55, 1.0, edge));
	// A net of cracks: wide at the edges, hair-thin in the middle.
	vec2 k = w / crack_size + (vec2(fine, grain(w / 60.0 + 0.5)) - 0.5) * 0.035;
	float gap = texture(crack_tex, k).r;
	float gap2 = texture(crack_tex, k + vec2(-2.0, -2.2) / crack_size).r;
	float only = mix(0.35, 1.0, edge) * smoothstep(0.42, 0.6, grain(w / 520.0 + 0.8));
	float wide = mix(0.018, 0.05, edge);
	c *= 1.0 + 0.5 * (1.0 - smoothstep(0.0, wide * 1.3, gap2)) * cracks * only;
	c *= 1.0 - 0.85 * (1.0 - smoothstep(wide * 0.3, wide, gap)) * cracks * only;
	if (ground > 0.0) {   // dried mud, split into plates
		float mud = texture(crack_tex, w * vec2(1.0, 1.35) / 330.0 + (fine - 0.5) * 0.03).r;
		float dry = smoothstep(0.38, 0.62, textureLod(grain_tex, w / 1500.0 + 0.45, 1.0).r) * mix(0.55, 1.0, edge);
		c *= 1.0 - 0.62 * (1.0 - smoothstep(0.0, 0.05, mud)) * dry * ground;
		c *= 1.0 + 0.16 * smoothstep(0.03, 0.2, mud) * dry * ground;
	}
	if (ice > 0.0) {   // black ice: light trapped in sheets, white lace of cracks
		float deep = textureLod(grain_tex, w * vec2(0.6, 1.3) / 2300.0 + 0.6, 2.0).r;
		float vein = textureLod(grain_tex, w * vec2(0.5, 1.6) / 1300.0 + deep * 0.3, 1.0).r;
		vec3 black = mix(vec3(0.085, 0.092, 0.1), vec3(0.27, 0.285, 0.3), smoothstep(0.35, 0.75, deep * 0.6 + vein * 0.4));
		float lace = 1.0 - smoothstep(0.0, 0.028, gap);
		float lace2 = 1.0 - smoothstep(0.0, 0.05, texture(crack_tex, w / 170.0 + 0.3).r);
		float below = 1.0 - smoothstep(0.0, 0.12, texture(crack_tex, k + vec2(0.012, 0.02)).r);
		black += vec3(0.1, 0.105, 0.11) * below * 0.8;
		black += vec3(0.5, 0.52, 0.54) * lace * mix(0.45, 0.9, edge) * (0.4 + 0.6 * fine);
		black += vec3(0.24, 0.25, 0.26) * lace2 * smoothstep(0.5, 0.62, grain(w / 330.0)) * mix(0.3, 1.0, edge);
		c = mix(c, black * (0.8 + 0.4 * smoothstep(0.1, 0.5, dot(c, vec3(0.33)))), ice);
	}
	// Dried stains with darker rims.
	float s = grain(w / 300.0 + 0.55) * 0.7 + fine * 0.3;
	float st = smoothstep(0.54, 0.68, s);
	float rim = st * (1.0 - smoothstep(0.64, 0.74, s));
	c = mix(c, c * stain_color.rgb * 4.5, (st * 0.5 + rim * 0.15) * stains * mix(0.55, 1.0, edge));
	// Ash has drifted into everything, deepest along the walls.
	float a = drift(w);
	float level = mix(0.7, 0.49, edge) + (0.5 - ash) * 0.35;
	float cover = smoothstep(level - 0.02, level + 0.17, a + (grain(w / 34.0) - 0.5) * 0.09);
	float thin = smoothstep(level - 0.2, level + 0.1, a);
	vec2 an = slope_of(a, drift(w + vec2(9.0, 0.0)), drift(w + vec2(0.0, 9.0)));
	float alit = clamp(0.55 + dot(an, vec2(0.7, 0.75)) * 14.0, 0.0, 1.0);
	vec3 dust = ash_color.rgb * (0.5 + 0.62 * alit) * (0.86 + 0.28 * grain(w / 16.0));
	c = mix(c, dust * 0.8, thin * 0.22 * mix(0.5, 1.0, edge));
	c = mix(c, dust, cover * mix(0.3, 0.74, edge));
	// Water: only in the low places.
	float low = textureLod(grain_tex, w * vec2(0.7, 1.4) / 1500.0 + 0.27, 1.0).r * 0.94 + fine * 0.06;
	float pool = wet > 0.0 ? smoothstep(wet, wet - 0.012, low) : 0.0;
	float shore = wet > 0.0 ? smoothstep(wet + 0.05, wet, low) : 0.0;
	c *= 1.0 - shore * 0.45;
	c = mix(c, vec3(0.045, 0.047, 0.052), pool * 0.85);
	COLOR = vec4(c, clamp(1.0 - pool * 0.95 - ice * 0.35 * (1.0 - cover), 0.02, 1.0));
	if (nothing) {
		COLOR = vec4(0.0);
	}
}

shader_type canvas_item;
// ONE DEPTH OF THE DEAD CITY. menu_ruins.gd draws plain shapes into a picture:
//   red = how much light the face catches, green = something burning inside,
//   blue = a hole (windows, broken arches), alpha = the shape.
// This turns it into weathered stone: edges eaten away, courses of masonry,
// rain stains, soot, ash lying on every ledge, light on the side of the sun,
// and fog rising from below.
uniform sampler2D noise_tex : repeat_enable, filter_linear_mipmap;
uniform vec2 sun = vec2(0.7, 0.3);
uniform vec4 dark : source_color = vec4(0.05, 0.05, 0.055, 1.0);
uniform vec4 light : source_color = vec4(0.3, 0.29, 0.28, 1.0);
uniform vec4 fog : source_color = vec4(0.25, 0.24, 0.235, 1.0);
uniform vec4 rim : source_color = vec4(0.6, 0.55, 0.48, 1.0);
uniform float fog_top = 0.4;       // where the fog begins (screen heights)...
uniform float fog_low = 0.75;      // ...and where it has swallowed everything
uniform float fog_max = 0.95;
uniform float erode = 4.0;         // pixels
uniform float stone = 1.0;         // how clear the masonry is
uniform float blur = 0.0;          // out of focus (the nearest things)
uniform float ash = 0.6;
uniform float seed = 0.0;
uniform bool keep = false;         // for the picture that is kept: no fog yet, embers at their middle

float tex(vec2 v) {
	return texture(noise_tex, v).r;
}
vec4 pic(sampler2D pt, vec2 px, vec2 uv) {
	if (blur > 0.0) {
		vec4 s = vec4(0.0);
		for (int i = 0; i < 9; i++) {
			float a = float(i) * 2.4;
			s += texture(pt, uv + vec2(cos(a), sin(a)) * sqrt(float(i) / 9.0) * blur * px);
		}
		return s / 9.0;
	}
	return texture(pt, uv);
}
float solid(sampler2D pt, vec2 uv) {
	vec4 c = texture(pt, uv);
	return c.a * (1.0 - smoothstep(0.35, 0.65, c.b));
}
varying vec4 tint;
void vertex() {
	tint = COLOR;     // (inside fragment() COLOR already holds the picture)
}
void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 p = UV / px / 1080.0 + seed;                    // in screen heights
	vec2 bite = vec2(tex(p * 5.0), tex(p * 5.0 + 0.37)) - 0.5;
	bite += (vec2(tex(p * 17.0 + 0.1), tex(p * 17.0 + 0.6)) - 0.5) * 0.6;
	vec2 uv = UV + bite * erode * 2.0 * px;
	vec4 c = pic(TEXTURE, px, uv);
	float a = c.a * (1.0 - smoothstep(0.35, 0.65, c.b));
	if (a < 0.004) {
		COLOR = vec4(0.0);
	} else {
		float tone = c.r / max(c.a, 0.01);
		float big = tex(p * 1.7);
		float mid = tex(p * 6.3 + 0.2);
		float fine = tex(p * 23.0);
		// courses of stone, half worn away
		vec2 b = p * vec2(52.0, 88.0);
		b.x += floor(b.y) * 0.5;
		vec2 j = abs(fract(b) - 0.5);
		float joint = max(smoothstep(0.4, 0.48, j.y), smoothstep(0.42, 0.48, j.x)) * smoothstep(0.42, 0.6, mid) * stone;
		float cell = fract(sin(dot(floor(b), vec2(12.99, 78.2))) * 437.5);
		tone *= 0.62 + 0.5 * mid + 0.42 * (fine - 0.35);
		tone *= 1.0 - 0.3 * stone * (cell - 0.5);
		tone *= 1.0 - 0.45 * joint;
		// rain has run down it for a hundred years
		float stain = tex(vec2(p.x * 13.0, p.y * 0.9 + big * 0.2));
		if (stone < 0.01) {
			stain = tex(p * vec2(2.2, 7.0));      // (bare ground: drifts, not rain)
		}
		tone *= 1.0 - 0.55 * smoothstep(0.5, 0.72, stain);
		tone += 0.13 * smoothstep(0.46, 0.3, stain) * tone;
		vec3 col = mix(dark.rgb, light.rgb, clamp(tone, 0.0, 1.3));
		col *= 0.75 + 0.5 * big;
		// light from the ring, ash on the ledges
		vec2 to = normalize((sun - UV) * vec2(1.0, px.x / px.y) + 0.0001) * px;
		float edge = 1.0 - solid(TEXTURE, uv + to * 2.6);
		float soft = 1.0 - solid(TEXTURE, uv + to * 7.0);
		float close = exp(-length((UV - sun) * vec2(1.0, px.x / px.y)) * 2.0);
		col += rim.rgb * (edge * 0.75 + soft * 0.2) * (0.12 + 1.15 * close) * (0.4 + fine);
		float top = 1.0 - solid(TEXTURE, uv - vec2(0.0, px.y * 3.5));
		col += vec3(0.36, 0.35, 0.335) * top * ash * (0.3 + 0.9 * mid);
		// embers behind the windows
		float flick = keep ? 0.8 : 0.8 + 0.2 * sin(TIME * 2.3 + p.x * 40.0) * sin(TIME * 5.1 + p.x * 90.0);
		col += vec3(0.72, 0.27, 0.085) * c.g * flick;
		if (!keep) {   // fog
		float roll = tex(vec2(p.x * 0.5 + TIME * 0.004, p.y * 1.1 - TIME * 0.001)) - 0.5;
		float f = smoothstep(fog_top, fog_low, UV.y + roll * 0.24) * fog_max;
		col = mix(col, fog.rgb * (0.8 + 0.5 * tex(vec2(p.x * 0.9 - TIME * 0.005, p.y * 2.0))), f);
		}
		COLOR = vec4(col, a) * tint;
	}
}

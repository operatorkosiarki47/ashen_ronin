shader_type canvas_item;
// THE FLOOR'S SURFACE, laid over the painted floor picture (and still lit by
// the arena's lights): fine grit, darker stains and damp patches, a little
// colour drift, and wear in the middle where every fight is fought.

uniform vec2 world_size = vec2(1700.0, 1050.0);
uniform float grit = 0.11;
uniform float stains = 0.22;
uniform vec4 stain_color : source_color = vec4(0.25, 0.2, 0.18, 1.0);
uniform float wear = 0.08;

float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	for (int k = 0; k < 4; k++) {
		v += a * noise(p);
		p = turn * p * 2.03 + vec2(3.1, 7.7);
		a *= 0.5;
	}
	return v / 0.9375;
}

void fragment() {
	vec4 c = COLOR;
	vec2 w = UV * world_size;
	// Grit: speckles of two sizes.
	float g = noise(w * 0.9) * 0.5 + noise(w * 0.3) * 0.5;
	c.rgb *= 1.0 + (g - 0.5) * grit * 2.0;
	// Stains: big soft blotches, darker and tinted, with crisper rims.
	float s = fbm(w / 170.0);
	float stain = smoothstep(0.52, 0.72, s);
	float rim = smoothstep(0.5, 0.53, s) - smoothstep(0.53, 0.6, s);
	c.rgb = mix(c.rgb, c.rgb * stain_color.rgb * 1.6, stain * stains);
	c.rgb *= 1.0 - rim * stains * 0.35;
	// Colour drift: some stones warmer, some colder.
	float d = fbm(w / 90.0 + 20.0) - 0.5;
	c.rgb *= vec3(1.0 + d * 0.12, 1.0, 1.0 - d * 0.12);
	// Wear: the middle is scuffed paler; the edges sink into grime.
	vec2 m = (UV - 0.5) * vec2(1.0, 1.4);
	float centre = smoothstep(0.55, 0.0, length(m));
	c.rgb *= 1.0 + centre * wear;
	c.rgb *= mix(0.72, 1.0, smoothstep(0.62, 0.3, max(abs(UV.x - 0.5), abs(UV.y - 0.5))));
	COLOR = c;
}

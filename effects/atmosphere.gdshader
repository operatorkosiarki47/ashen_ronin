shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// THE AIR OF AN ARENA, drawn over the whole floor (world space, so it moves
// with the camera):
//   - FOG: slow, rolling clouds of mist (layered noise), thicker at the edges
//   - LIGHT SHAFTS: soft beams of light falling through windows / the canopy,
//     swaying gently, with motes drifting in them

uniform vec4 fog_color : source_color = vec4(0.5, 0.45, 0.45, 1.0);
uniform float fog_amount = 0.12;
uniform vec4 ray_color : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float ray_amount = 0.0;
uniform float ray_angle = 0.45;     // radians from vertical
uniform vec2 world_size = vec2(1600.0, 930.0);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p, int octaves) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < octaves; k++) {
		v += a * noise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 w = UV * world_size;
	// Fog: two layers drifting different ways.
	// (3 + 2 layers of noise: soft mist needs no more, and it keeps the GPU cool)
	float f = fbm(w / 260.0 + vec2(TIME * 0.025, TIME * 0.01), 3) * 1.0714;
	f = f * 0.6 + 0.4 * fbm(w / 140.0 - vec2(TIME * 0.04, -TIME * 0.015), 2) * 1.25;
	float edge = smoothstep(0.25, 0.5, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	float fog = smoothstep(0.35, 0.85, f) * fog_amount * (0.6 + 0.8 * edge);
	// Light shafts: soft stripes along a slant, swaying, broken up by noise.
	if (ray_amount <= 0.0) {   // (arenas without shafts skip all of this)
		COLOR = vec4(fog_color.rgb * fog, fog);
	} else {
	vec2 dir = vec2(sin(ray_angle), cos(ray_angle));
	float across = dot(w, vec2(dir.y, -dir.x));
	float along = dot(w, dir);
	float sway = sin(TIME * 0.3) * 18.0;
	float beams = pow(max(0.0, sin((across + sway) / 95.0) * 0.5 + 0.5), 6.0);
	beams *= 0.35 + 0.65 * noise(vec2(across / 160.0, TIME * 0.08));
	beams *= smoothstep(0.0, 0.4, UV.y + 0.2) * (0.7 + 0.3 * sin(along / 300.0 + TIME * 0.2));
	float motes = step(0.996, hash(floor(w / 3.0) + floor(TIME * 2.0))) * beams;
	float ray = (beams * 0.9 + motes * 2.0) * ray_amount;
	vec3 rgb = fog_color.rgb * fog + ray_color.rgb * ray;
	COLOR = vec4(rgb, fog);
	}
}

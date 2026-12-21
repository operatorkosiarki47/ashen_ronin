shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// THE AIR OF AN ARENA, drawn over the whole floor (world space, so it moves
// with the camera):
//   - FOG: slow, rolling banks of mist (warped layered noise), thicker toward
//     the back wall and the edges, thin where the fight is
//   - LIGHT SHAFTS: soft beams of light falling through windows / the canopy,
//     swaying gently, with motes of dust glittering in them

uniform vec4 fog_color : source_color = vec4(0.5, 0.45, 0.45, 1.0);
uniform float fog_amount = 0.12;
uniform vec4 ray_color : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float ray_amount = 0.0;
uniform float ray_angle = 0.45;     // radians from vertical
uniform vec2 world_size = vec2(1600.0, 930.0);

// A hash without sin(): sin of big numbers loses precision on many GPUs and
// turns smooth noise into hard-edged blocks.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);   // smoother than smoothstep: no creases
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	mat2 turn = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));   // each layer turned: no grid lines
	for (int k = 0; k < 4; k++) {
		v += a * noise(p);
		p = turn * p * 2.02 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v / 0.9375;
}

void fragment() {
	vec2 w = UV * world_size;
	float t = TIME;
	// Fog: the noise is pushed around by another noise, so it curls like smoke.
	vec2 q = w / 300.0;
	vec2 warp = vec2(fbm(q + vec2(t * 0.03, 0.0)), fbm(q + vec2(5.2, 1.3) - vec2(0.0, t * 0.02)));
	float f = fbm(q + warp * 1.4 + vec2(t * 0.015, t * 0.006));
	float edge = smoothstep(0.22, 0.5, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	float back = smoothstep(0.55, 0.0, UV.y);   // the far wall drowns in mist
	float fog = smoothstep(0.3, 0.9, f) * fog_amount * (0.45 + 0.9 * edge + 0.5 * back);
	vec3 rgb = fog_color.rgb * fog;
	if (ray_amount > 0.0) {   // (arenas without shafts skip all of this)
		vec2 dir = vec2(sin(ray_angle), cos(ray_angle));
		float across = dot(w, vec2(dir.y, -dir.x));
		float along = dot(w, dir);
		float sway = sin(t * 0.3) * 18.0;
		float beams = pow(max(0.0, sin((across + sway) / 110.0) * 0.5 + 0.5), 5.0);
		beams *= 0.3 + 0.7 * noise(vec2(across / 170.0, t * 0.08));
		beams *= smoothstep(-0.1, 0.45, UV.y + 0.15) * (0.7 + 0.3 * sin(along / 300.0 + t * 0.2));
		// Dust: tiny specks drifting slowly down the beams.
		vec2 drift = (w + vec2(t * 6.0, t * 14.0)) / 14.0;
		vec2 cell = floor(drift);
		vec2 spot = vec2(hash(cell + 3.7), hash(cell + 8.1)) * 0.6 + 0.2;
		float speck = smoothstep(0.12, 0.0, length(fract(drift) - spot));
		float motes = step(0.97, hash(cell)) * speck * beams;
		float ray = (beams * 0.8 + motes * 2.5) * ray_amount;
		rgb += ray_color.rgb * ray;
	}
	COLOR = vec4(rgb, fog);
}

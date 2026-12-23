shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// THE AIR OF AN ARENA, over everything in it (world space): two layers of slow
// ash-grey fog sliding past each other, thick along the walls, thin where the
// fight is; and pale shafts of dead light with dust in them.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 fog_color : source_color = vec4(0.4, 0.4, 0.41, 1.0);
uniform float fog_amount = 0.25;
uniform vec4 ray_color : source_color = vec4(0.8, 0.82, 0.85, 1.0);
uniform float ray_amount = 0.0;
uniform float ray_angle = 0.45;
uniform vec2 world_size = vec2(1600.0, 930.0);
uniform vec2 origin = vec2(-1500.0, -1150.0);
uniform vec2 half_size = vec2(800.0, 465.0);
uniform float top = -450.0;

void fragment() {
	vec2 w = origin + UV * world_size;
	float t = TIME;
	float swirl = texture(grain_tex, w / 1700.0 + vec2(t * 0.003, -t * 0.002)).r;
	float far = texture(grain_tex, w * vec2(1.0, 1.9) / 1500.0 + vec2(t * 0.006, 0.0) + swirl * 0.22).r;
	float near = texture(grain_tex, w * vec2(1.0, 1.7) / 780.0 + vec2(-t * 0.011, t * 0.002) + swirl * 0.3).r;
	float f = smoothstep(0.36, 0.78, far * 0.6 + near * 0.4);
	float edge = smoothstep(0.35, 1.05, length((w - vec2(0.0, 15.0)) / half_size));
	float low = exp(-abs(w.y - top - 10.0) / 85.0);          // it lies at the foot of the walls
	float fog = f * fog_amount * (0.22 + 0.9 * edge) + low * fog_amount * (0.35 + 0.5 * near);
	fog = clamp(fog, 0.0, 0.8);
	vec3 rgb = fog_color.rgb * fog;
	if (ray_amount > 0.0) {
		vec2 dir = vec2(sin(ray_angle), cos(ray_angle));
		float across = dot(w, vec2(dir.y, -dir.x));
		float along = dot(w, dir);
		float beams = texture(grain_tex, vec2(across / 1300.0 + t * 0.0012, 0.37)).r * 0.65 + texture(grain_tex, vec2(across / 420.0 - t * 0.002, 0.71)).r * 0.35;
		beams = smoothstep(0.5, 0.72, beams);
		beams *= smoothstep(top - 320.0, top - 60.0, w.y) * smoothstep(top + 900.0, top + 250.0, w.y);
		beams *= 0.6 + 0.8 * texture(grain_tex, vec2(across / 300.0, along / 900.0 - t * 0.012)).r;
		rgb += ray_color.rgb * beams * ray_amount * 0.13;
	}
	COLOR = vec4(rgb, fog);
}

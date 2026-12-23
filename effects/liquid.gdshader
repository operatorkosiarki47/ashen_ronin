shader_type canvas_item;
// WHAT LIES IN THE PITS: lava that is almost dead (black crust, a few seams
// still breathing) and black water, still as a mirror.

uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D crack_tex : repeat_enable, filter_linear_mipmap;
uniform vec4 deep : source_color = vec4(0.02, 0.022, 0.026, 1.0);
uniform vec4 bright : source_color = vec4(0.32, 0.34, 0.37, 1.0);
uniform bool lava = false;

varying vec2 world;
varying float glow;

void vertex() {
	world = VERTEX;
}

void fragment() {
	vec2 p = world * vec2(1.0, 1.6);
	float t = TIME;
	float slow = texture(grain_tex, p / 620.0 + vec2(t * 0.003, 0.0)).r;
	vec3 c;
	glow = 0.0;
	if (lava) {
		vec2 q = p / 330.0 + (slow - 0.5) * 0.06 + vec2(t * 0.0014, 0.0);
		float gap = texture(crack_tex, q).r;
		float lump = texture(grain_tex, p / 90.0).r;
		c = deep.rgb * (0.55 + 1.1 * lump) * smoothstep(0.0, 0.14, gap);
		float alive = smoothstep(0.4, 0.66, texture(grain_tex, p / 480.0 + vec2(0.0, t * 0.006)).r);
		float breath = 0.7 + 0.3 * sin(t * 0.9 + slow * 30.0);
		glow = (smoothstep(0.075, 0.0, gap) + smoothstep(0.26, 0.0, gap) * 0.28) * (0.16 + alive * breath);
		c += bright.rgb * glow * 1.25 + vec3(0.5, 0.3, 0.12) * pow(glow, 3.0) * 0.5;
	} else {
		float cloud = texture(grain_tex, p * vec2(0.55, 1.5) / 520.0 + vec2(t * 0.004, slow * 0.05)).r;
		float skin = texture(grain_tex, p / 150.0 + vec2(-t * 0.004, t * 0.003)).r;
		c = mix(deep.rgb, bright.rgb, smoothstep(0.45, 0.8, cloud) * 0.5);
		float scum = smoothstep(0.6, 0.66, skin * 0.6 + slow * 0.4);     // ash floats on it
		c = mix(c, bright.rgb * 0.62, scum * 0.55);
		c += bright.rgb * smoothstep(0.012, 0.0, abs(cloud - 0.56)) * 0.22;
	}
	COLOR = vec4(c, 1.0);
}

void light() {   // lava lights itself; water only glints
	LIGHT = vec4(LIGHT_COLOR.rgb * (COLOR.rgb + vec3(lava ? 0.0 : 0.035)) * LIGHT_ENERGY * (lava ? 0.35 : 1.0), LIGHT_COLOR.a);
}

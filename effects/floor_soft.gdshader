shader_type canvas_item;
render_mode unshaded, blend_disabled;
// THE FLOOR, SOFTENED. Runs ONCE over the finished floor (floor_paint.gdshader)
// and is kept as a picture, so the shader that shows it every frame
// (floor_detail.gdshader) has almost nothing left to work out.
//   slopes off: the colours, with only some of the fine detail left (the floor
//               is a stage, not a picture to read); alpha = how dry it is
//   slopes on:  which way every edge and crack leans (red, green; 0.5 = flat)

uniform bool slopes = false;
uniform float relief = 5.0;
uniform float detail = 0.36;     // how much of the cracks, grit and ash stays

float bright(sampler2D pic, vec2 uv) {
	return dot(texture(pic, uv).rgb, vec3(0.33));
}

void fragment() {
	if (slopes) {
		vec2 px = TEXTURE_PIXEL_SIZE * 1.3;
		vec2 slope = vec2(bright(TEXTURE, UV - vec2(px.x, 0.0)) - bright(TEXTURE, UV + vec2(px.x, 0.0)), bright(TEXTURE, UV - vec2(0.0, px.y)) - bright(TEXTURE, UV + vec2(0.0, px.y))) * relief;
		COLOR = vec4(clamp(slope, vec2(-0.6), vec2(0.6)) / 1.2 + 0.5, 0.0, 1.0);
	} else {
		vec4 c = texture(TEXTURE, UV);
		vec2 far1 = TEXTURE_PIXEL_SIZE * 7.0;
		vec2 far2 = TEXTURE_PIXEL_SIZE * 15.0;
		vec3 soft = vec3(0.0);
		for (int k = 0; k < 6; k++) {
			float a = float(k) * 1.0472;
			soft += texture(TEXTURE, UV + vec2(cos(a), sin(a)) * far1).rgb + texture(TEXTURE, UV + vec2(cos(a + 0.52), sin(a + 0.52)) * far2).rgb;
		}
		COLOR = vec4(mix(soft / 12.0, c.rgb, detail), c.a);
	}
}

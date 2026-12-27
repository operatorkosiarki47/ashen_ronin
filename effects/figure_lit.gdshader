shader_type canvas_item;
// A PAINTED FIGURE IN FIRELIGHT: the side of every fold and plate that faces a
// torch catches it, the far side sinks. (Never fully dark: he must stay readable.)

#include "res://effects/light_map.gdshaderinc"

uniform float relief = 1.0;
uniform float lift = 1.12;     // the paintings are dark: how much light they drink

void vertex() {
	lit_at = place_in_light(MODEL_MATRIX, VERTEX);
	lit_axes = axes_in_light(MODEL_MATRIX);
}

void fragment() {
	if (light_area.z > 0.0) {
		vec3 here = light_here();
		vec2 n = lit_axes.xy * NORMAL.x + lit_axes.zw * NORMAL.y;
		float facing = 0.95 + dot(n, light_side(here)) * 1.05 * relief;
		COLOR.rgb *= 1.0 + here * lift * clamp(facing, 0.25, 2.2) / light_dark;
	}
}

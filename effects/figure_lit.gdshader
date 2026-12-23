shader_type canvas_item;
// A PAINTED FIGURE IN FIRELIGHT: the side of every fold and plate that faces a
// torch catches it, the far side sinks. (Never fully dark: he must stay readable.)

uniform float relief = 1.0;
uniform float lift = 1.12;     // the paintings are dark: how much light they drink

void light() {
	float facing = 0.95 + dot(NORMAL.xy, LIGHT_DIRECTION.xy) * 1.05 * relief;
	LIGHT = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * lift * clamp(facing, 0.25, 2.2), LIGHT_COLOR.a);
}

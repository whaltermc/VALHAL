shader_type spatial;
render_mode unshaded, cull_disabled;
// Waterfall: scrolling vertical streaks with soft top/bottom edges, used as a
// translucent plane over the voxel water column of Mananap Falls.

uniform vec4 water_color : source_color = vec4(0.75, 0.88, 0.95, 1.0);
uniform float speed = 0.9;
uniform float streaks = 14.0;
uniform float opacity : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	float flow = fract(UV.y * 1.0 + TIME * speed);
	float stripe = fract(UV.x * streaks + flow * 0.4);
	float streak = smoothstep(0.0, 0.45, stripe) * smoothstep(1.0, 0.55, stripe);
	float top_fade = smoothstep(0.0, 0.12, UV.y);
	float bottom_fade = smoothstep(1.0, 0.85, UV.y);
	float a = (0.35 + 0.65 * streak) * top_fade * bottom_fade * opacity;
	ALBEDO = water_color.rgb;
	ALPHA = a;
}
